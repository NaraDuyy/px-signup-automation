import socket, threading, base64, sys, time

PROXY_FILE = r"C:\px-signup\proxy.txt"
TEST_HOST = ("www.roblox.com", 443)


def parse(line):
    rest = line.split("://", 1)[1]
    cred, hostport = rest.split("@", 1)
    host, port = hostport.rsplit(":", 1)
    return (host, int(port)), base64.b64encode(cred.encode()).decode()


def test(up, auth, timeout=7):
    try:
        s = socket.create_connection(up, timeout=timeout)
        req = ("CONNECT %s:%d HTTP/1.1\r\nHost: %s:%d\r\nProxy-Authorization: Basic %s\r\n\r\n"
               % (TEST_HOST[0], TEST_HOST[1], TEST_HOST[0], TEST_HOST[1], auth)).encode()
        s.sendall(req)
        resp = s.recv(4096)
        s.close()
        return b" 200 " in resp.split(b"\r\n")[0]
    except Exception:
        return False


lines = []
with open(PROXY_FILE, "r", encoding="utf-8", errors="ignore") as f:
    for ln in f:
        ln = ln.strip()
        if ln.startswith("http") and "@" in ln:
            lines.append(ln)
if not lines:
    print("no proxy lines", flush=True)
    sys.exit(1)

UP = None
AUTH = None
tried = 0
for ln in lines:
    if tried >= 40:
        break
    try:
        up, auth = parse(ln)
    except Exception:
        continue
    tried += 1
    if test(up, auth):
        UP, AUTH = up, auth
        print("upstream ok", up[0], up[1], "idx", tried, flush=True)
        break
    print("upstream dead", up[0], up[1], "idx", tried, flush=True)

if UP is None:
    print("no working upstream in first %d lines" % tried, flush=True)
    sys.exit(2)

UP_A = UP  # type: ignore[assignment]
AUTH_A = AUTH  # type: ignore[assignment]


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
        hlines = head.split(b"\r\n")
        method, target, _ver = hlines[0].decode().split(" ", 2)
        up = socket.create_connection(UP_A, timeout=25)
        if method.upper() == "CONNECT":
            req = ("CONNECT %s HTTP/1.1\r\nHost: %s\r\nProxy-Authorization: Basic %s\r\n\r\n"
                   % (target, target, AUTH_A)).encode()
            up.sendall(req)
            resp = up.recv(8192)
            c.sendall(resp)
            if b" 200 " not in resp.split(b"\r\n")[0]:
                up.close()
                c.close()
                return
        else:
            keep = [l for l in hlines[1:] if not l.lower().startswith((b"proxy-", b"connection"))]
            req = b"\r\n".join([hlines[0]] + keep + [
                ("Proxy-Authorization: Basic " + AUTH_A).encode(), b"Connection: close"]) + b"\r\n\r\n" + body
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
