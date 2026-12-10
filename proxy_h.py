import socket, threading, sys

LISTEN = ("0.0.0.0", 8899)

def pipe(a, b):
    try:
        while True:
            r, _, _ = __import__("select").select([a, b], [], [], 60)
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
        try: a.close()
        except Exception: pass
        try: b.close()
        except Exception: pass

def handle(c):
    try:
        c.settimeout(30)
        buf = b""
        while b"\r\n\r\n" not in buf:
            d = c.recv(4096)
            if not d:
                return
            buf += d
        head = buf.split(b"\r\n\r\n")[0].decode("latin-1")
        line = head.split("\r\n")[0]
        method, target, _ = line.split(" ")
        if method.upper() == "CONNECT":
            host, port = target.rsplit(":", 1)
            s = socket.create_connection((host, int(port)), 20)
            c.sendall(b"HTTP/1.1 200 Connection Established\r\n\r\n")
            pipe(c, s)
        else:
            host = target.split("/")[2]
            path = "/" + "/".join(target.split("/")[3:])
            s = socket.create_connection((host, 80), 20)
            s.sendall(buf.split(b"\r\n\r\n")[0].replace(target.encode(), path.encode()) + b"\r\n\r\n")
            pipe(c, s)
    except Exception:
        try: c.close()
        except Exception: pass

srv = socket.socket()
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(LISTEN)
srv.listen(200)
print("proxy on", LISTEN, flush=True)
while True:
    c, a = srv.accept()
    threading.Thread(target=handle, args=(c,), daemon=True).start()
