"""VaultProxies relay: same semantics as relay_multi.py but reads vp_lines.txt and pins a sticky session."""
import base64
import os
import random
import select
import socket
import string
import sys
import threading
import time

BASE = r"C:\px-signup"


def arg(flag, default):
    try:
        return sys.argv[sys.argv.index(flag) + 1]
    except Exception:
        return default


PORT = int(arg("--port", "18080"))
LINE = int(arg("--line", "1"))
SESSION = arg("--session", "")
LOG = os.path.join(BASE, "relay_vp_%d.log" % PORT)

lines = [l.strip() for l in open(os.path.join(BASE, "vp_lines.txt"), encoding="utf-8", errors="ignore") if "@" in l]
if not lines:
    raise SystemExit("no vp lines")
raw = lines[(LINE - 1) % len(lines)]
cred, hostport = raw.split("@", 1)
user, pw = cred.split(":", 1)
UP_HOST, _, UP_PORT = hostport.partition(":")
UP_PORT = int(UP_PORT or 10808)

if not SESSION:
    SESSION = "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(6))
if "-sess-" in user:
    head, tail = user.split("-sess-", 1)
    rest = ""
    if "-" in tail:
        rest = "-" + tail.split("-", 1)[1]
    user = head + "-sess-" + SESSION + rest
elif "session-" in user:
    head, tail = user.split("session-", 1)
    rest = ""
    if "-" in tail:
        rest = "-" + tail.split("-", 1)[1]
    user = head + "session-" + SESSION + rest

AUTH = "Basic " + base64.b64encode(("%s:%s" % (user, pw)).encode()).decode()


def log(msg):
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(time.strftime("%H:%M:%S ") + msg + "\n")


def pipe(a, b):
    try:
        while True:
            r, _, _ = select.select([a, b], [], [], 120)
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
        parts = head.split(b"\r\n")[0].decode("latin1").split(" ")
        if len(parts) < 3:
            conn.close()
            return
        method, target = parts[0], parts[1]
        up = socket.create_connection((UP_HOST, UP_PORT), timeout=20)
        if method.upper() == "CONNECT":
            up.sendall(("CONNECT %s HTTP/1.1\r\nHost: %s\r\nProxy-Authorization: %s\r\n\r\n"
                        % (target, target, AUTH)).encode())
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
            keep = [l for l in head.split(b"\r\n")[1:] if not l.lower().startswith(b"proxy-")]
            out = head.split(b"\r\n")[0] + b"\r\n" + b"\r\n".join(keep) + \
                b"\r\nProxy-Authorization: " + AUTH.encode() + b"\r\n\r\n"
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
    log("LISTEN %d line=%d session=%s upstream=%s:%d" % (PORT, LINE, SESSION, UP_HOST, UP_PORT))
    print("listening %d upstream=%s:%d session=%s" % (PORT, UP_HOST, UP_PORT, SESSION), flush=True)
    while True:
        try:
            c, a = s.accept()
            threading.Thread(target=handle, args=(c, a), daemon=True).start()
        except Exception as e:
            log("ACCEPT-ERR %s" % e)


if __name__ == "__main__":
    main()
