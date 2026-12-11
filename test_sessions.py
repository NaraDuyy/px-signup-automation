import base64, socket, ssl, random, string

LINES = [l.strip() for l in open(r"C:\px-signup\nettify.txt", encoding="utf-8", errors="ignore") if "@" in l]
cred, host = LINES[0].split("@", 1)
user, pw = cred.split(":", 1)
hostname, port = host.split(":")
orig = user.split("session-")[1].split("-")[0]


def test(session):
    u = user.replace("session-" + orig, "session-" + session)
    auth = base64.b64encode(("%s:%s" % (u, pw)).encode()).decode()
    s = socket.create_connection((hostname, int(port)), timeout=25)
    s.sendall(("CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n"
               "Proxy-Authorization: Basic %s\r\n\r\n" % auth).encode())
    resp = b""
    while b"\r\n\r\n" not in resp:
        c = s.recv(4096)
        if not c:
            break
        resp += c
    first = resp.split(b"\r\n")[0].decode("latin1")
    if " 200" not in first:
        print("  %-8s -> %s" % (session, first))
        s.close()
        return
    ss = ssl.create_default_context().wrap_socket(s, server_hostname="api.ipify.org")
    ss.sendall(b"GET / HTTP/1.0\r\nHost: api.ipify.org\r\n\r\n")
    data = b""
    while True:
        c = ss.recv(4096)
        if not c:
            break
        data += c
    body = data.split(b"\r\n\r\n", 1)[-1].decode("latin1", "ignore").strip()
    print("  %-8s -> %s" % (session, body))
    ss.close()


print("original session %s:" % orig)
test(orig)
print("random sessions:")
for _ in range(4):
    s = "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(6))
    try:
        test(s)
    except Exception as e:
        print("  %-8s -> ERR %s" % (s, e))
