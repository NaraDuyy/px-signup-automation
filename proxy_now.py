import base64
import json
import os
import re
import socket
import ssl
import urllib.request

BASE = r"C:\px-signup"
cands = []
for name in os.listdir(BASE):
    low = name.lower()
    if ("proxy" in low or "vault" in low) and low.endswith((".txt", ".env")):
        p = os.path.join(BASE, name)
        try:
            n = sum(1 for l in open(p, encoding="utf-8", errors="replace") if "@" in l)
            mt = os.path.getmtime(p)
            cands.append((name, n, mt))
        except Exception:
            pass
print("=== proxy-ish files ===")
for name, n, mt in sorted(cands, key=lambda x: -x[2]):
    import datetime
    print("%-24s lines=%d mtime=%s" % (name, n, datetime.datetime.fromtimestamp(mt).strftime("%m-%d %H:%M")))

def shapes(path, limit=3):
    out = []
    for line in open(path, encoding="utf-8", errors="replace"):
        line = line.strip()
        if "@" not in line:
            continue
        u = line.split("://")[-1]
        cred, host = u.rsplit("@", 1)
        if ":" in cred:
            user, pw = cred.split(":", 1)
        else:
            user, pw = cred, ""
        out.append((user, pw, host))
        if len(out) >= limit:
            break
    return out

def masked(user):
    parts = user.split("-")
    if len(parts) > 1:
        return parts[0][:4] + "...-" + "-".join(parts[1:])
    return user[:3] + "..."

def test_line(user, host, pw="", timeout=12):
    h, _, p = host.partition(":")
    p = int(p or 10808)
    auth = base64.b64encode(("%s:%s" % (user, pw)).encode()).decode()
    try:
        s = socket.create_connection((h, p), timeout=timeout)
    except Exception as e:
        return "TCP_FAIL %s" % type(e).__name__
    try:
        req = ("CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\nProxy-Authorization: Basic %s\r\n\r\n" % auth)
        s.sendall(req.encode())
        resp = s.recv(200).decode("latin1", "replace")
        code = resp.split()[1] if len(resp.split()) > 1 else "?"
        if code != "200":
            s.close()
            return "CONNECT_%s %s" % (code, resp.split("\r\n")[0][:80])
        ctx = ssl.create_default_context()
        ss = ctx.wrap_socket(s, server_hostname="api.ipify.org")
        ss.sendall(b"GET / HTTP/1.1\r\nHost: api.ipify.org\r\nConnection: close\r\n\r\n")
        data = ss.recv(400).decode("latin1", "replace")
        body = data.split("\r\n\r\n", 1)[-1].strip()
        ss.close()
        return "OK ip=%s" % body[:40]
    except Exception as e:
        return "TLS_FAIL %s" % type(e).__name__

for fname in ("proxy_vault.txt", "proxy_new.txt", "proxy.txt"):
    p = os.path.join(BASE, fname)
    if not os.path.exists(p):
        print("\n%s MISSING" % fname)
        continue
    print("\n=== %s ===" % fname)
    rows = shapes(p)
    if not rows:
        print("no user@host lines")
        continue
    for user, pw, host in rows:
        m = re.search(r"life-(\d+)", user)
        print("line: %s host=%s %s -> %s" % (masked(user), host, ("life-" + m.group(1)) if m else "", test_line(user, host, pw)))
