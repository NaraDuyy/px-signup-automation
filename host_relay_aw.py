Warning: Permanently added '100.115.116.16' (ED25519) to the list of known hosts.
** WARNING: connection is not using a post-quantum key exchange algorithm.
** This session may be vulnerable to "store now, decrypt later" attacks.
** The server may need to be upgraded. See https://openssh.com/pq.html
import base64, socket, sys, threading, time, os, argparse

BASE = r"C:\px-signup"
UP_HOST, UP_PORT = "na-dc.vaultproxies.com", 10808
AP = argparse.ArgumentParser()
AP.add_argument("--port", type=int, default=18080)
AP.add_argument("--line", type=int, default=0)
AP.add_argument("--session", default="")
AP.add_argument("--up", default="")
ARGS = AP.parse_args()
if ARGS.up:
    _h, _, _p = ARGS.up.partition(":")
    UP_HOST, UP_PORT = _h, int(_p or 10808)
LISTEN_PORT = ARGS.port
LOG = os.path.join(BASE, "relay_%d.log" % LISTEN_PORT)
open(LOG, "a", encoding="utf-8").write("### start up=%s:%d listen=%d sess=%s\n" % (UP_HOST, UP_PORT, LISTEN_PORT, ARGS.session))

def load_lines():
    p = os.path.join(BASE, "nettify.txt")
    with open(p, "r", encoding="utf-8", errors="ignore") as f:
        ls = [l.strip() for l in f if "@" in l]
    return ls

def pick_line():
    ls = load_lines()
    sel = os.path.join(BASE, "relay_select.txt")
    idx = 0
    if ARGS.line > 0:
        idx = ARGS.line - 1
    elif os.path.exists(sel):
        try:
            idx = int(open(sel).read().strip()) - 1
        except Exception:
            idx = 0
    if not ls:
        raise SystemExit("no upstream lines")
    return ls[idx % len(ls)]

LINE = pick_line()
CRED = LINE.split("@")[0]
if ARGS.session:
    _u, _, _pw = CRED.partition(":")
    CRED = _u.split("-session-")[0] + "-session-" + ARGS.session + ":" + _pw
AUTH = "Basic " + base64.b64encode(CRED.encode()).decode()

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
        lines = head.split(b"\r\n")
        parts = lines[0].decode("latin1").split(" ")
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
                up.close(); conn.close(); return
            log("CONNECT-OK %s" % target)
            conn.sendall(b"HTTP/1.1 200 Connection Established\r\n\r\n")
            if rest:
                up.sendall(rest)
            pipe(conn, up)
        else:
            up = socket.create_connection((UP_HOST, UP_PORT), timeout=20)
            keep = [l for l in lines[1:] if not l.lower().startswith(b"proxy-")]
            out = lines[0] + b"\r\n" + b"\r\n".join(keep) + b"\r\nProxy-Authorization: " + AUTH.encode() + b"\r\n\r\n"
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
    s.bind(("0.0.0.0", LISTEN_PORT))
    s.listen(64)
    log("LISTEN %d upstream=%s" % (LISTEN_PORT, CRED.split("-session-")[0] + "-session-" + (CRED.split("-session-")[1].split("-")[0] if "-session-" in CRED else "?")))
    while True:
        try:
            c, a = s.accept()
            threading.Thread(target=handle, args=(c, a), daemon=True).start()
        except Exception as e:
            log("ACCEPT-ERR %s" % e)

if __name__ == "__main__":
    main()
