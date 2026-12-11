import base64
import os
import random
import socket
import string
import sys
import threading
import time

BASE = r"C:\px-signup"
UP_HOST, UP_PORT = "eu-1.nettify.xyz", 8080


def arg(flag, default):
    try:
        return sys.argv[sys.argv.index(flag) + 1]
    except Exception:
        return default


PORT = int(arg("--port", "18080"))
LINE = int(arg("--line", "1"))
SESSION = arg("--session", "")
LOG = os.path.join(BASE, "relay_%d.log" % PORT)

lines = [l.strip() for l in open(os.path.join(BASE, "nettify.txt"), encoding="utf-8", errors="ignore") if "@" in l]
if not lines:
    raise SystemExit("no upstream lines")
raw = lines[(LINE - 1) % len(lines)]
cred, host = raw.split("@", 1)
user, pw = cred.split(":", 1)

if not SESSION:
    SESSION = "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(6))
if "session-" in user:
    head = user.split("session-")[0]
    tailparts = user.split("session-")[1].split("-", 1)
    rest = ("-" + tailparts[1]) if len(tailparts) > 1 else ""
    user = head + "session-" + SESSION + rest

AUTH = "Basic " + base64.b64encode(("%s:%s" % (user, pw)).encode()).decode()


def log(msg):
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(time.strftime("%H:%M:%S ") + msg + "\n")


def pipe(a, b):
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


def handle(conn, addr):
    try:
        conn.settimeout(30)
        data = b""
        while b"\r\n\r\n" not in data:
            c = conn.recv(65536)
            if not c:
                conn.close()
                return
            data += c
        head, rest = data.split(b"\r\n\r\n", 1)
        lines_ = head.split(b"\r\n")
        parts = lines_[0].decode("latin1").split(" ")
        if len(parts) < 3:
            conn.close()
            return
        method, target = parts[0], parts[1]
        if method.upper() == "CONNECT":
            up = socket.create_connection((UP_HOST, UP_PORT), timeout=20)
            req = ("CONNECT %s HTTP/1.1\r\nHost: %s\r\nProxy-Authorization: %s\r\n\r\n"
                   % (target, target, AUTH))
            up.sendall(req.encode())
            resp = b""
            while b"\r\n\r\n" not in resp:
                c = up.recv(4096)
                if not c:
                    break
                resp += c
            first = resp.split(b"\r\n")[0]
            if b" 200" not in first:
                log("CONNECT-FAIL %s %s" % (target, first.decode("latin1", "ignore")))
                conn.sendall(b"HTTP/1.1 502 Bad Gateway\r\n\r\n")
                up.close()
                conn.close()
                return
            log("CONNECT-OK %s" % target)
            conn.sendall(b"HTTP/1.1 200 Connection Established\r\n\r\n")
            if rest:
                up.sendall(rest)
            pipe(conn, up)
        else:
            up = socket.create_connection((UP_HOST, UP_PORT), timeout=20)
            keep = [l for l in lines_[1:] if not l.lower().startswith(b"proxy-")]
            out = lines_[0] + b"\r\n" + b"\r\n".join(keep) + b"\r\nProxy-Authorization: " + AUTH.encode() + b"\r\n\r\n"
            log("HTTP %s %s" % (method, target[:90]))
            up.sendall(out + rest)
            pipe(conn, up)
    except Exception as e:
        log("ERR %s" % e)
        try:
            conn.close()
        except Exception:
            pass


def main():
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("0.0.0.0", PORT))
    s.listen(64)
    log("LISTEN %d line=%d session=%s" % (PORT, LINE, SESSION))
    print("listening %d line=%d session=%s" % (PORT, LINE, SESSION), flush=True)
    while True:
        try:
            c, a = s.accept()
            threading.Thread(target=handle, args=(c, a), daemon=True).start()
        except Exception as e:
            log("ACCEPT-ERR %s" % e)


if __name__ == "__main__":
    main()
