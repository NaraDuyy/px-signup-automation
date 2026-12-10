"""Local HTTP CONNECT forwarder that injects upstream proxy auth. Self-healing."""
import socket, threading, base64, sys, time, itertools, traceback

PROXY_FILE = r"C:\px-signup\proxy.txt"
LOG = r"C:\px-signup\fwd3.log"
BIND = ("127.0.0.1", 8888)

_lines = []
with open(PROXY_FILE, "r", encoding="utf-8", errors="ignore") as f:
    for ln in f:
        ln = ln.strip()
        if ln.startswith("http") and "@" in ln:
            _lines.append(ln)


def parse(line):
    rest = line.split("://", 1)[1]
    cred, hostport = rest.split("@", 1)
    host, port = hostport.rsplit(":", 1)
    return (host, int(port)), base64.b64encode(cred.encode()).decode()


_lines = [_lines[i] for i in range(0, len(_lines), max(1, len(_lines) // 40))] or _lines
_idx = 0
_lock = threading.Lock()
UP = None
AUTH = None


def log(msg):
    try:
        with open(LOG, "a", encoding="utf-8") as f:
            f.write("%s %s\n" % (time.strftime("%H:%M:%S"), msg))
    except Exception:
        pass


def pick(timeout=6):
    global UP, AUTH, _idx
    for k in range(len(_lines)):
        i = (_idx + k) % len(_lines)
        try:
            up, auth = parse(_lines[i])
        except Exception:
            continue
        try:
            s = socket.create_connection(up, timeout=timeout)
            s.close()
        except Exception:
            continue
        with _lock:
            UP, AUTH = up, auth
            _idx = (i + 1) % len(_lines)
        log("upstream %s:%d idx=%d" % (up[0], up[1], i + 1))
        return True
    return False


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
    c.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    up = None
    try:
        c.settimeout(30)
        data = b""
        while b"\r\n\r\n" not in data:
            d = c.recv(8192)
            if not d:
                return
            data += d
        head, _, body = data.partition(b"\r\n\r\n")
        hlines = head.split(b"\r\n")
        method, target, _ver = hlines[0].decode("latin-1").split(" ", 2)

        if UP is None or not pick():
            log("no upstream for %s" % target[:60])
            return

        up = socket.create_connection(UP, timeout=25)
        up.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        if method.upper() == "CONNECT":
            req = ("CONNECT %s HTTP/1.1\r\nHost: %s\r\nProxy-Authorization: Basic %s\r\n\r\n"
                   % (target, target, AUTH)).encode()
            up.sendall(req)
            resp = b""
            while b"\r\n\r\n" not in resp:
                d = up.recv(4096)
                if not d:
                    break
                resp += d
            c.sendall(resp)
            code = resp.split(b"\r\n")[0].decode("latin-1") if resp else "NO_RESP"
            log("CONNECT %s -> %s" % (target[:60], code))
            if b" 200 " not in resp.split(b"\r\n")[0]:
                return
            c.settimeout(None)
            threading.Thread(target=pipe, args=(c, up), daemon=True).start()
            pipe(up, c)
        else:
            keep = [l for l in hlines if not l.lower().startswith(b"proxy-")]
            keep = [keep[0]] + [l for l in keep[1:] if not l.lower().startswith(b"connection")]
            req = b"\r\n".join(keep + [
                ("Proxy-Authorization: Basic " + AUTH).encode(), b"Connection: close"]) + b"\r\n\r\n" + body
            up.sendall(req)
            c.settimeout(None)
            threading.Thread(target=pipe, args=(c, up), daemon=True).start()
            pipe(up, c)
    except Exception:
        log("ERR " + traceback.format_exc().splitlines()[-1][:120])
    finally:
        for s in (c, up):
            try:
                s.close()
            except Exception:
                pass


def main():
    open(LOG, "w").close()
    if not pick():
        log("FATAL no upstream")
        return 2
    srv = socket.socket()
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(BIND)
    srv.listen(200)
    log("listening %s:%d lines=%d" % (BIND[0], BIND[1], len(_lines)))
    while True:
        try:
            c, _ = srv.accept()
            threading.Thread(target=handle, args=(c,), daemon=True).start()
        except Exception:
            log("accept ERR")
            time.sleep(0.2)


if __name__ == "__main__":
    sys.exit(main() or 0)
