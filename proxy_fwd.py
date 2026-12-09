import socket, threading, base64, sys

# Minimal CONNECT forwarder: local 127.0.0.1:8888 -> authenticated upstream proxy.
# Reads the first usable line of proxy.txt (scheme://user:pass@host:port).
line = ""
with open(r"C:\px-signup\proxy.txt", "r", encoding="utf-8", errors="ignore") as f:
    for ln in f:
        ln = ln.strip()
        if ln.startswith("http") and "@" in ln:
            line = ln
            break
if not line:
    print("no proxy line")
    sys.exit(1)

rest = line.split("://", 1)[1]
cred, hostport = rest.split("@", 1)
host, port = hostport.rsplit(":", 1)
UP = (host, int(port))
AUTH = base64.b64encode(cred.encode()).decode()
print("upstream", host, port, flush=True)


def pipe(a, b):
    try:
        while True:
            d = a.recv(65536)
            if not d:
                break
            b.sendall(d)
    except Exception:
        pass
    finally:
        try:
            b.shutdown(socket.SHUT_WR)
        except Exception:
            pass


def handle(c):
    try:
        data = b""
        while b"\r\n\r\n" not in data:
            d = c.recv(8192)
            if not d:
                return
            data += d
        head, _, body = data.partition(b"\r\n\r\n")
        lines = head.split(b"\r\n")
        method, target, _ver = lines[0].decode().split(" ", 2)
        up = socket.create_connection(UP, timeout=25)
        if method.upper() == "CONNECT":
            req = ("CONNECT %s HTTP/1.1\r\nHost: %s\r\nProxy-Authorization: Basic %s\r\n\r\n"
                   % (target, target, AUTH)).encode()
            up.sendall(req)
            resp = up.recv(8192)
            c.sendall(resp)
            if b" 200 " not in resp.split(b"\r\n")[0]:
                up.close(); c.close(); return
        else:
            keep = [l for l in lines[1:] if not l.lower().startswith((b"proxy-", b"connection"))]
            req = b"\r\n".join([lines[0]] + keep +
                               [("Proxy-Authorization: Basic " + AUTH).encode(), b"Connection: close"]) + b"\r\n\r\n" + body
            up.sendall(req)
        threading.Thread(target=pipe, args=(c, up), daemon=True).start()
        pipe(up, c)
    except Exception:
        pass
    finally:
        try:
            c.close()
        except Exception:
            pass


srv = socket.socket()
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("127.0.0.1", 8888))
srv.listen(100)
print("listening 127.0.0.1:8888", flush=True)
while True:
    c, _ = srv.accept()
    threading.Thread(target=handle, args=(c,), daemon=True).start()
