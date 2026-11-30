"""Does joining a game require the auth ticket at all?

ZeroFarm is cookie-only (hasPassword=False) and US-born cookies play fine, so
test the HTTP join endpoint with just a cookie, from BR and US:
  POST https://gamejoin.roblox.com/v1/join-game  {"placeId": ...}
If BR returns a join script, then bots join without ever minting a ticket.
"""
import json
import re

import requests

PLACE = 920587237
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/141.0.0.0 Safari/537.36 Edg/141.0.0.0")

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]
src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
us = [f"http://{user}-geo-us-sess-jn{i}-life-600:{pwd}@{host}:{port}" for i in range(3)]

rows = []
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        rows.append(parts)
rows = rows[-40:]

fresh = []
for u, p, c in reversed(rows):
    if len(fresh) >= 3:
        break
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": c},
                         proxies={"http": us[0], "https": us[0]}, timeout=15)
        if r.ok:
            fresh.append((u, c))
    except Exception:
        continue
print("fresh:", [u for u, _ in fresh])
if not fresh:
    raise SystemExit("no live cookies")


def join(uname, ck, proxy, label):
    s = requests.Session()
    s.trust_env = False
    P = {"http": proxy, "https": proxy}
    h = {"User-Agent": UA, "Content-Type": "application/json",
         "Referer": "https://www.roblox.com/", "Origin": "https://www.roblox.com"}
    r0 = s.post("https://gamejoin.roblox.com/v1/join-game", headers=h,
                json={"placeId": PLACE}, cookies={".ROBLOSECURITY": ck},
                timeout=25, proxies=P)
    csrf = r0.headers.get("x-csrf-token")
    if csrf:
        h["x-csrf-token"] = csrf
        r0 = s.post("https://gamejoin.roblox.com/v1/join-game", headers=h,
                    json={"placeId": PLACE}, cookies={".ROBLOSECURITY": ck},
                    timeout=25, proxies=P)
    body = r0.text[:100].replace("\n", " ")
    ok = "joinScriptUrl" in r0.text or "jobId" in r0.text or "Ticket" in r0.text
    print(f"  {label:3s} {uname:20s} {r0.status_code} "
          f"join_script={'YES' if ok else 'no'} {body[:70]}")


for (label, px), (uname, ck) in zip((("US", us[1]), ("BR", br[0]), ("BR", br[1] if len(br) > 1 else br[0])), fresh):
    join(uname, ck, px, label)
