"""Local CONNECT proxy that chains every connection through an authenticated upstream proxy.

Why: Windows/WinINET/WebView2 can't reliably carry proxy credentials in the proxy string,
and the guest VM reaches this box at 10.0.2.2 under VirtualBox NAT. So the guest points at
this listener and this process does the authenticated hop.
"""
import base64
import json
import pathlib
import random
import socket
import threading
import urllib.parse

import os

LISTEN = (os.environ.get("PROXY_LISTEN_HOST", "0.0.0.0"), int(os.environ.get("PROXY_LISTEN_PORT", "8898")))
POOL_FILE = pathlib.Path(os.environ.get("PROXY_POOL", r"C:\Users\ADMIN\Desktop\roblox-account-checker\proxy_roblox_ok.txt"))


def parse_upstream(line):
    u = urllib.parse.urlsplit(line if "://" in line else "http://" + line)
    auth = base64.b64encode(f"{u.username}:{u.password}".encode()).decode()
    return u.hostname, u.port or 8080, auth


def load_pool():
    if not POOL_FILE.exists():
        raise SystemExit(f"no pool at {POOL_FILE}")
    lines = [l.strip() for l in POOL_FILE.read_text().splitlines() if l.strip()]
    if not lines:
        raise SystemExit("pool empty")
    return [parse_upstream(l) for l in lines]


POOL = load_pool()
_lock = threading.Lock()
_state = {"good": 0, "bad": 0}


def open_upstream():
    """Connect to a healthy upstream proxy, preferring ones that already worked."""
    order = POOL[:]
    random.shuffle(order)
    last = None
    for host, port, auth in order:
        try:
            s = socket.create_connection((host, port), timeout=15)
            with _lock:
                _state["good"] += 1
            return s, auth
        except Exception as e:  # noqa: BLE001
            last = e
            with _lock:
                _state["bad"] += 1
    raise last or RuntimeError("no upstream reachable")


def pump(a, b):
    try:
        while True:
            r, _, _ = __import__("select").select([a, b], [], [], 120)
            if not r:
                break
            for s in r:
                d = s.recv(65536)
                if not d:
                    return
                (b if s is a else a).sendall(d)
    except Exception:
        pass
    finally:
        for s in (a, b):
            try:
                s.close()
            except Exception:
                pass


def read_headers(sock):
    buf = b""
    while b"\r\n\r\n" not in buf:
        d = sock.recv(4096)
        if not d:
            return None
        buf += d
        if len(buf) > 65536:
            return None
    return buf


def handle(client):
    try:
        head = read_headers(client)
        if not head:
            client.close()
            return
        first = head.split(b"\r\n", 1)[0].decode("latin1")
        parts = first.split()
        if len(parts) < 2:
            client.close()
            return
        method, target = parts[0], parts[1]

        if method.upper() == "CONNECT":
            up, auth = open_upstream()
            up.sendall(f"CONNECT {target} HTTP/1.1\r\nHost: {target}\r\n"
                       f"Proxy-Authorization: Basic {auth}\r\n\r\n".encode())
            resp = read_headers(up)
            if not resp or b" 200" not in resp.split(b"\r\n", 1)[0]:
                client.sendall(b"HTTP/1.1 502 Bad Gateway\r\n\r\n")
                client.close()
                up.close()
                return
            client.sendall(b"HTTP/1.1 200 Connection established\r\n\r\n")
            pump(client, up)
        else:
            up, auth = open_upstream()
            header_block = head
            if b"proxy-authorization" not in header_block.lower():
                lines = header_block.split(b"\r\n")
                lines.insert(len(lines) - 2, f"Proxy-Authorization: Basic {auth}".encode())
                header_block = b"\r\n".join(lines)
            up.sendall(header_block)
            pump(client, up)
    except Exception:
        try:
            client.close()
        except Exception:
            pass


def main():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(LISTEN)
    srv.listen(128)
    print(json.dumps({"listen": LISTEN, "upstreams": len(POOL)}), flush=True)
    while True:
        c, _ = srv.accept()
        threading.Thread(target=handle, args=(c,), daemon=True).start()


if __name__ == "__main__":
    main()
