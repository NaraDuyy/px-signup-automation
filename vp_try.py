"""Try VaultProxies DC username shapes against both gateways; print status only."""
import base64
import random
import socket
import ssl
import string

SRC = r"C:\px-signup\proxy_main_backup.txt"
line = open(SRC, encoding="utf-8", errors="replace").readline().strip()
u = line.split("://")[-1]
cred, host = u.rsplit("@", 1)
ACCT, PW = cred.split(":", 1)
print("account=%s pwlen=%d old_host=%s" % (ACCT.split("-")[0], len(PW), host))


def sid(n=6):
    return "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(n))


def probe(user, host, port=10808):
    auth = base64.b64encode(("%s:%s" % (user, PW)).encode()).decode()
    try:
        s = socket.create_connection((host, port), timeout=12)
    except Exception as e:
        return "TCP_FAIL %s" % type(e).__name__
    try:
        s.sendall(("CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n"
                   "Proxy-Authorization: Basic %s\r\n\r\n" % auth).encode())
        resp = s.recv(200).decode("latin1", "replace")
        code = resp.split()[1] if len(resp.split()) > 1 else "?"
        if code != "200":
            s.close()
            return "HTTP %s %s" % (code, resp.split("\r\n")[0][:40])
        ctx = ssl.create_default_context()
        ss = ctx.wrap_socket(s, server_hostname="api.ipify.org")
        ss.sendall(b"GET / HTTP/1.1\r\nHost: api.ipify.org\r\nConnection: close\r\n\r\n")
        body = ss.recv(400).decode("latin1", "replace").split("\r\n\r\n", 1)[-1].strip()
        ss.close()
        return "OK %s" % body[:32]
    except Exception as e:
        return "TLS_FAIL %s" % type(e).__name__


variants = [
    ("bare", ACCT),
    ("session", "%s-session-%s" % (ACCT, sid())),
    ("geo-session", "%s-geo-us-session-%s" % (ACCT, sid())),
    ("geo-sess-life", "%s-geo-us-sess-%s-life-600" % (ACCT, sid(8))),
    ("us-session", "%s-us-session-%s" % (ACCT, sid())),
]
for gw in ("na-dc.vaultproxies.com", "eu-dc.vaultproxies.com"):
    for name, user in variants:
        print("%-14s %-16s %s -> %s" % (gw.split(".")[0], name, user.split("-", 1)[1] if "-" in user else "(bare)", probe(user, gw)))
