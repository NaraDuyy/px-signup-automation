"""For the ten accounts that returned ticket_401: is the session valid, and what
does the ticket endpoint actually say?"""
import re

import requests

TEN = ["RoyalCobra624044", "GentleFalcon391554", "GoldenGecko232351",
       "CleverOtter751163", "VelvetDragon464386", "FiercePuffin154617",
       "RapidQuail305126", "NimbleFox121885", "ShadowBison792341",
       "CleverRaven681774"]

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]

accts = {}
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        accts[parts[0]] = parts[2]

for i, name in enumerate(TEN):
    ck = accts.get(name)
    if not ck:
        print(f"{name}: not in created.txt")
        continue
    px = br[i % len(br)]
    s = requests.Session()
    s.cookies.set(".ROBLOSECURITY", ck, domain=".roblox.com")
    s.proxies = {"http": px, "https": px}
    try:
        a = s.get("https://users.roblox.com/v1/users/authenticated", timeout=25)
        who = a.json().get("name") if a.ok else a.text[:60]
        # CSRF then ticket
        lo = s.post("https://auth.roblox.com/v2/logout", timeout=25)
        csrf = lo.headers.get("x-csrf-token", "")
        t = s.post("https://auth.roblox.com/v1/authentication-ticket",
                   headers={"rbxauthenticationnegotiation": "1",
                            "referer": "https://www.roblox.com/camel",
                            "Content-Type": "application/json",
                            "x-csrf-token": csrf},
                   json={}, timeout=25)
        print(f"{name:20s} auth={a.status_code}({who}) logout={lo.status_code} "
              f"csrf={'y' if csrf else 'n'} ticket={t.status_code} {t.text[:70]}")
    except Exception as e:
        print(f"{name:20s} {type(e).__name__}: {str(e)[:70]}")
