"""Does a fresh -session- id give a fresh exit IP? And does a repeated one pin it?"""
import os
import random
import re

import requests

base = os.path.dirname(os.path.abspath(__file__))
rows = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]
line = next(r for r in rows if "coldproxy" in r)

m = re.match(r"(http://)([^:]+):([^@]+)@(.+)", line)
scheme, user, pw, tail = m.groups()
sess = re.search(r"-session-(\d+)", user).group(1)
base_user = user.split("-session-")[0]
print(f"line session id = {sess}")

def fetch(u):
    proxy = f"{scheme}{u}:{pw}@{tail}"
    try:
        r = requests.get("https://ipinfo.io/json", proxies={"http": proxy, "https": proxy}, timeout=30)
        d = r.json()
        return f"{d.get('ip')} {d.get('org','')[:38]}"
    except Exception as e:
        return f"ERR {type(e).__name__}: {str(e)[:60]}"

print("same session, twice:")
for _ in range(2):
    print("  ", fetch(user))

print("fresh session ids:")
for _ in range(3):
    new = random.randint(10**8, 10**9 - 1)
    u = f"{base_user}-country-us-session-{new}-time-30m"
    print(f"  sess={new}", fetch(u))
