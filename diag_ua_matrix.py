"""Is the BR refusal about country, or about the request's fingerprint (UA)?

Four combinations, one fresh live cookie each so no attempt contaminates the
next:
  US+UA, US-noUA, BR+UA, BR-noUA
"""
import re

import requests

PLACE = "920587237"
GAME_URL = f"https://www.roblox.com/games/{PLACE}/Adopt-Me"
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/141.0.0.0 Safari/537.36 Edg/141.0.0.0")

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]
src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
us = [f"http://{user}-geo-us-sess-ua{i}-life-600:{pwd}@{host}:{port}" for i in range(3)]

rows = []
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        rows.append(parts)
rows = rows[-30:]

fresh = []
for u, p, c in reversed(rows):
    if len(fresh) >= 4:
        break
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": c},
                         proxies={"http": us[0], "https": us[0]}, timeout=15)
        if r.ok:
            fresh.append((u, c))
    except Exception:
        continue
print(f"fresh live cookies: {[u for u, _ in fresh]}")
if not fresh:
    raise SystemExit("no live cookies")


def attempt(uname, ck, proxy, label, with_ua):
    s = requests.Session()
    s.trust_env = False
    P = {"http": proxy, "https": proxy}
    h0 = {"User-Agent": UA} if with_ua else {}
    lo = s.post("https://auth.roblox.com/v2/logout",
                headers=h0, cookies={".ROBLOSECURITY": ck}, timeout=20, proxies=P)
    csrf = lo.headers.get("x-csrf-token")
    if not csrf:
        print(f"  {label:8s} {uname:20s} no csrf ({lo.status_code})")
        return
    h = {"rbxauthenticationnegotiation": "1",
         "Content-Type": "application/json",
         "x-csrf-token": csrf,
         "referer": GAME_URL,
         "origin": "https://www.roblox.com"}
    if with_ua:
        h["User-Agent"] = UA
    t = s.post("https://auth.roblox.com/v1/authentication-ticket",
               headers=h, cookies={".ROBLOSECURITY": ck}, timeout=20, proxies=P)
    print(f"  {label:8s} {uname:20s} {t.status_code} "
          f"ticket={'YES' if t.headers.get('rbx-authentication-ticket') else 'no'}")


combos = [("US+UA", us[1], True), ("US-noUA", us[2], False),
          ("BR+UA", br[0], True), ("BR-noUA", br[1] if len(br) > 1 else br[0], False)]
for (label, px, ua), (uname, ck) in zip(combos, fresh):
    attempt(uname, ck, px, label, ua)
