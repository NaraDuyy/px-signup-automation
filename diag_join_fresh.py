"""Fresh-cookie test: can a US-born session mint a join ticket from BR?

Picks the newest accounts in created.txt, finds one whose cookie is alive *now*,
then immediately tries camel-style (globalize) and join-style minting from US
and BR, before the session ages out.
"""
import re

import requests

PLACE = "920587237"
GAME_URL = f"https://www.roblox.com/games/{PLACE}/Adopt-Me"

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]
src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
us = [f"http://{user}-geo-us-sess-fr{i}-life-600:{pwd}@{host}:{port}" for i in range(3)]

rows = []
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        rows.append(parts)
rows = rows[-8:]
print(f"{len(rows)} recent account(s) to probe")

ck = uname = None
for u, p, c in reversed(rows):
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": c},
                         proxies={"http": us[0], "https": us[0]}, timeout=20)
        if r.ok:
            ck, uname = c, u
            print(f"fresh live cookie: {u} ({len(c)} chars, id={r.json().get('id')})")
            break
    except Exception:
        continue
if not ck:
    raise SystemExit("no live cookie among recent accounts")


def mint(proxy, label, mode):
    s = requests.Session()
    s.trust_env = False
    P = {"http": proxy, "https": proxy}
    lo = s.post("https://auth.roblox.com/v2/logout",
                cookies={".ROBLOSECURITY": ck}, timeout=20, proxies=P)
    csrf = lo.headers.get("x-csrf-token")
    if not csrf:
        print(f"  {label:4s} {mode:5s}: no csrf ({lo.status_code})")
        return
    h = {"rbxauthenticationnegotiation": "1",
         "Content-Type": "application/json",
         "x-csrf-token": csrf}
    if mode == "camel":
        h["referer"] = "https://www.roblox.com/camel"
    else:
        h["referer"] = GAME_URL
        h["origin"] = "https://www.roblox.com"
    t = s.post("https://auth.roblox.com/v1/authentication-ticket",
               headers=h, cookies={".ROBLOSECURITY": ck}, timeout=20, proxies=P)
    print(f"  {label:4s} {mode:5s}: {t.status_code} "
          f"ticket={'YES' if t.headers.get('rbx-authentication-ticket') else 'no'}")


for label, px in (("US", us[1]), ("BR", br[0])):
    mint(px, label, "camel")
    mint(px, label, "join")
