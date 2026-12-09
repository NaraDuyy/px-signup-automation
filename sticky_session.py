"""Does a -session-<id> username hold one exit for the length of an attempt?"""
import random
import string
import time

import requests

raw = ""
for line in open("proxy.txt", errors="ignore"):
    line = line.strip()
    if line:
        raw = line
        break

scheme, rest = raw.split("://", 1)
userpass, hostport = rest.rsplit("@", 1)
user, pwd = userpass.split(":", 1)
sid = "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(10))
url = f"{scheme}://{user}-session-{sid}:{pwd}@{hostport}"
px = {"http": url, "https": url}
print("session id length", len(sid), "username grew by", len("-session-") + len(sid), flush=True)

seen = []
for i in range(4):
    try:
        r = requests.get("https://api.ipify.org?format=json", proxies=px, timeout=20)
        ip = r.json().get("ip", "?")
    except Exception as e:
        ip = type(e).__name__
    seen.append(ip)
    print(f"t+{i * 45}s: {ip.split('.')[0]}.x.x.x", flush=True)
    if i < 3:
        time.sleep(45)
print("distinct over 135 s:", len(set(seen)))
