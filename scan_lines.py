import socket, base64, time, sys

PROXY_FILE = r"C:\px-signup\proxy.txt"
HOSTS = [("silver.roblox.com", 443), ("www.roblox.com", 443), ("lms-aws-us-east-1.roblox.com", 443)]

lines = []
with open(PROXY_FILE, "r", encoding="utf-8", errors="ignore") as f:
    for ln in f:
        ln = ln.strip()
        if ln.startswith("http") and "@" in ln:
            lines.append(ln)

print("pool=%d" % len(lines))


def parse(line):
    rest = line.split("://", 1)[1]
    cred, hostport = rest.split("@", 1)
    host, port = hostport.rsplit(":", 1)
    return (host, int(port)), base64.b64encode(cred.encode()).decode()


def test(up, auth, target, timeout=6):
    t0 = time.time()
    try:
        s = socket.create_connection(up, timeout=timeout)
        req = ("CONNECT %s:%d HTTP/1.1\r\nHost: %s:%d\r\nProxy-Authorization: Basic %s\r\n\r\n"
               % (target[0], target[1], target[0], target[1], auth)).encode()
        s.sendall(req)
        resp = s.recv(4096)
        s.close()
        ok = b" 200 " in resp.split(b"\r\n")[0]
        return ok, time.time() - t0
    except Exception as e:
        return False, time.time() - t0


best = []
for i, ln in enumerate(lines[:25], 1):
    try:
        up, auth = parse(ln)
    except Exception:
        continue
    results = []
    for h in HOSTS:
        ok, dt = test(up, auth, h)
        results.append((h[0], ok, round(dt, 2)))
    allok = all(r[1] for r in results)
    print("line%02d %s %s allok=%s" % (i, up[0], up[1], allok), results, flush=True)
    if allok:
        best.append((i, up, sum(r[2] for r in results)))

print("--- candidates ---")
for b in best[:5]:
    print("idx=%d upstream=%s:%s total=%.2fs" % (b[0], b[1][0], b[1][1], b[2]))
