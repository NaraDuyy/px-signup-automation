"""Local SOCKS5 bridge: accepts unauthenticated SOCKS5 on 127.0.0.1 and relays
each CONNECT to an upstream SOCKS5 that requires username/password.

Lets a per-process redirector (Proxifier) point at 127.0.0.1 with no credentials
while every connection still leaves through the authenticated US gateway, on one
sticky session so the exit IP stays constant.

    python socks5_bridge.py 1080 na-dc.vaultproxies.com 10808 USER PASS
"""
import select
import socket
import struct
import sys
import threading

LISTEN = int(sys.argv[1])
UP_HOST = sys.argv[2]
UP_PORT = int(sys.argv[3])
UP_USER = sys.argv[4]
UP_PASS = sys.argv[5]

LOG = threading.Lock()


def log(msg):
    with LOG:
        print(msg, flush=True)


def recv_exact(sock, n):
    buf = b""
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            raise ConnectionError("closed")
        buf += chunk
    return buf


def upstream_connect(host, port):
    s = socket.create_connection((UP_HOST, UP_PORT), timeout=25)
    s.sendall(b"\x05\x01\x02")                      # SOCKS5, one method: user/pass
    if recv_exact(s, 2) != b"\x05\x02":
        raise ConnectionError("upstream refused auth method")
    u = UP_USER.encode()
    p = UP_PASS.encode()
    s.sendall(b"\x01" + bytes([len(u)]) + u + bytes([len(p)]) + p)
    if recv_exact(s, 2)[1] != 0:
        raise ConnectionError("upstream auth failed")
    hb = host.encode()
    req = b"\x05\x01\x00\x03" + bytes([len(hb)]) + hb + struct.pack(">H", port)
    s.sendall(req)
    head = recv_exact(s, 4)
    if head[1] != 0:
        raise ConnectionError(f"upstream connect rc={head[1]}")
    atyp = head[3]
    if atyp == 1:
        recv_exact(s, 4)
    elif atyp == 3:
        recv_exact(s, recv_exact(s, 1)[0])
    elif atyp == 4:
        recv_exact(s, 16)
    recv_exact(s, 2)
    return s


def handle(client):
    up = None
    try:
        head = recv_exact(client, 2)
        n = head[1]
        recv_exact(client, n)
        client.sendall(b"\x05\x00")                 # no auth for local clients
        req = recv_exact(client, 4)
        if req[1] != 1:                             # CONNECT only
            client.sendall(b"\x05\x07\x00\x01\x00\x00\x00\x00\x00\x00")
            return
        atyp = req[3]
        if atyp == 1:
            host = socket.inet_ntoa(recv_exact(client, 4))
        elif atyp == 3:
            host = recv_exact(client, recv_exact(client, 1)[0]).decode()
        else:
            client.sendall(b"\x05\x08\x00\x01\x00\x00\x00\x00\x00\x00")
            return
        port = struct.unpack(">H", recv_exact(client, 2))[0]
        try:
            up = upstream_connect(host, port)
        except Exception as e:
            log(f"FAIL {host}:{port} {type(e).__name__}")
            client.sendall(b"\x05\x05\x00\x01\x00\x00\x00\x00\x00\x00")
            return
        client.sendall(b"\x05\x00\x00\x01\x00\x00\x00\x00\x00\x00")
        log(f"OK   {host}:{port}")
        while True:
            r, _, _ = select.select([client, up], [], [], 120)
            if not r:
                break
            for s in r:
                data = s.recv(65536)
                if not data:
                    return
                (up if s is client else client).sendall(data)
    except Exception:
        pass
    finally:
        for s in (client, up):
            try:
                s.close()
            except Exception:
                pass


srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("127.0.0.1", LISTEN))
srv.listen(64)
print(f"socks5 bridge on 127.0.0.1:{LISTEN} -> {UP_HOST}:{UP_PORT}", flush=True)
while True:
    c, _ = srv.accept()
    threading.Thread(target=handle, args=(c,), daemon=True).start()
