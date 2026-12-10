import socket, base64, subprocess, sys, time

PROXY_FILE = r"C:\px-signup\proxy.txt"
TARGET = ("clientsettingscdn.roblox.com", 443)


def parse(line):
    rest = line.split("://", 1)[1]
    cred, hostport = rest.split("@", 1)
    host, port = hostport.rsplit(":", 1)
    return (host, int(port)), base64.b64encode(cred.encode()).decode()


def tunnel(up, auth, timeout=6):
    try:
        s = socket.create_connection(up, timeout=timeout)
        req = ("CONNECT %s:%d HTTP/1.1\r\nHost: %s:%d\r\nProxy-Authorization: Basic %s\r\n\r\n"
               % (TARGET[0], TARGET[1], TARGET[0], TARGET[1], auth)).encode()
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

print("pool=%d" % len(lines), flush=True)
ok = []
for i, ln in enumerate(lines[:60], 1):
    try:
        up, auth = parse(ln)
    except Exception:
        continue
    good = tunnel(up, auth)
    print("connect idx=%d %s:%d -> %s" % (i, up[0], up[1], good), flush=True)
    if good:
        ok.append((i, ln))
    if len(ok) >= 5:
        break

print("tunnel_ok=%d" % len(ok), flush=True)
for i, ln in ok:
    try:
        r = subprocess.run(
            ["curl.exe", "-s", "-o", "NUL", "-w", "%{http_code}", "--max-time", "20",
             "-x", ln, "-A", "Roblox/WinInet", "https://%s/v2/client-version/WindowsPlayer" % TARGET[0]],
            capture_output=True, text=True, timeout=30)
        print("get idx=%d code=%s err=%s" % (i, r.stdout.strip(), r.stderr.strip()[:80]), flush=True)
    except Exception as e:
        print("get idx=%d EXC=%s" % (i, e), flush=True)
print("done", flush=True)
