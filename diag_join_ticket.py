"""Game-join tickets: does the ticket endpoint refuse BR only for the globalize
flavour, or for join-style requests too?

Variants per exit:
  A) referer camel (what globalize.py sends)
  B) referer = game page + origin (what the client sends when joining)
"""
import re

import requests

PLACE = "920587237"  # Adopt Me
GAME_URL = f"https://www.roblox.com/games/{PLACE}/Adopt-Me"

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]
src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
us = f"http://{user}-geo-us-sess-join1-life-600:{pwd}@{host}:{port}"

acct = None
for line in open("export_10_third.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3:
        acct = parts
        break
ck = acct[2]
print("account:", acct[0], f"cookie_len={len(ck)}")


def ticket(proxy, label, mode):
    s = requests.Session()
    s.trust_env = False
    P = {"http": proxy, "https": proxy}
    lo = s.post("https://auth.roblox.com/v2/logout",
                cookies={".ROBLOSECURITY": ck}, timeout=30, proxies=P)
    csrf = lo.headers.get("x-csrf-token")
    if not csrf:
        print(f"  {label:4s} {mode:8s}: no csrf ({lo.status_code})")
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
               headers=h, cookies={".ROBLOSECURITY": ck}, timeout=30, proxies=P)
    has = bool(t.headers.get("rbx-authentication-ticket"))
    print(f"  {label:4s} {mode:8s}: {t.status_code} ticket={'YES' if has else 'no'}")


for label, px in (("US", us), ("BR", br[0])):
    for mode in ("camel", "join"):
        ticket(px, label, mode)
