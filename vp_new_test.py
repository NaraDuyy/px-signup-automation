"""Test the supplied narernmnw1 credentials; find a working username shape and exit IP."""
import base64
import random
import socket
import ssl
import string

SRC = r"C:\px-signup\vp_new.txt"
cred = open(SRC, encoding="utf-8", errors="replace").readline().strip()
user, pw = cred.split(":", 1)
print("user=%s pwlen=%d" % (user, len(pw)))


def sid(n=6):
    return "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(n))


def probe(u, host, port=10808, timeout=15):
    auth = base64.b64encode(("%s:%s" % (u, pw)).encode()).decode()
    try:
        s = socket.create_connection((host, port), timeout=timeout)
    except Exception as e:
        return None, "TCP_FAIL %s" % type(e).__name__
    try:
        s.sendall(("CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n"
                   "Proxy-Authorization: Basic %s\r\n\r\n" % auth).encode())
        resp = s.recv(200).decode("latin1", "replace")
        parts = resp.split()
        code = parts[1] if len(parts) > 1 else "?"
        if code != "200":
            s.close()
            return None, "HTTP %s %s" % (code, resp.split("\r\n")[0][:50])
        ctx = ssl.create_default_context()
        ss = ctx.wrap_socket(s, server_hostname="api.ipify.org")
        ss.sendall(b"GET / HTTP/1.1\r\nHost: api.ipify.org\r\nConnection: close\r\n\r\n")
        body = ss.recv(400).decode("latin1", "replace").split("\r\n\r\n", 1)[-1].strip()
        ss.close()
        return body[:40], "OK"
    except Exception as e:
        return None, "TLS_FAIL %s" % type(e).__name__


variants = [
    ("bare", user),
    ("session", "%s-session-%s" % (user, sid())),
    ("geo-us-sess-life", "%s-geo-us-sess-%s-life-600" % (user, sid(8))),
    ("geo-us-session", "%s-geo-us-session-%s" % (user, sid())),
]
working = []
for gw in ("na-dc.vaultproxies.com", "eu-dc.vaultproxies.com"):
    for name, u in variants:
        ip, status = probe(u, gw)
        print("%-5s %-17s %s" % (gw.split(".")[0], name, (status + " " + ip) if ip else status))
        if ip:
            working.append((gw, u, ip))
print("WORKING=%d" % len(working))
for gw, u, ip in working[:1]:
    open(r"C:\px-signup\vp_ok.txt", "w", encoding="utf-8").write("%s|%s|%s|%s\n" % (u, pw, gw, ip))
    print("saved_vp_ok=1 exit=%s" % ip)
