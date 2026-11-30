"""Diagnose ticket_401 on freshly created accounts.

Checks each recent cookie against /v1/users/authenticated through both a BR and
a US exit, so we can tell 'dead cookie' apart from 'BR blocked'.
"""
import re

import requests

req = requests.Session()

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]
src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
us = [f"http://{user}-geo-us-sess-probe{i}-life-300:{pwd}@{host}:{port}" for i in range(2)]

accts = []
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        accts.append(parts)

for uname, pwd_, ck in accts[-3:]:
    print(f"\n{uname}  cookie_len={len(ck)} prefix={ck[:12]!r} tail={ck[-14:]!r}")
    for label, proxies in (("BR", br[:2]), ("US", us)):
        for i, p in enumerate(proxies):
            try:
                r = req.get("https://users.roblox.com/v1/users/authenticated",
                            cookies={".ROBLOSECURITY": ck},
                            proxies={"http": p, "https": p}, timeout=25)
                body = r.text[:80].replace("\n", " ")
                print(f"   {label}{i}: {r.status_code} {body}")
            except Exception as e:
                print(f"   {label}{i}: {type(e).__name__}: {str(e)[:60]}")
