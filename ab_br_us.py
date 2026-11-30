"""A/B: same account, same cookie — ticket exchange over BR vs US exit."""
import re

import requests

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
us = [f"http://{user}-geo-us-sess-ab{i}-life-300:{pwd}@{host}:{port}" for i in range(2)]

accts = []
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        accts.append(parts)
accts.reverse()

checked = 0
for uname, pwd_, ck in accts:
    if checked >= 2:
        break
    for label, px in (("BR", br[0]), ("US", us[0])):
        s = requests.Session()
        s.cookies.set(".ROBLOSECURITY", ck, domain=".roblox.com")
        s.proxies = {"http": px, "https": px}
        try:
            a = s.get("https://users.roblox.com/v1/users/authenticated", timeout=30)
            if not a.ok:
                if label == "BR":
                    print(f"{uname:20s} {label}: auth={a.status_code} (stale, skipping pair)")
                break
            lo = s.post("https://auth.roblox.com/v2/logout", timeout=30)
            csrf = lo.headers.get("x-csrf-token", "")
            t = s.post("https://auth.roblox.com/v1/authentication-ticket",
                       headers={"rbxauthenticationnegotiation": "1",
                                "referer": "https://www.roblox.com/camel",
                                "Content-Type": "application/json",
                                "x-csrf-token": csrf},
                       json={}, timeout=30)
            has = bool(t.headers.get("rbx-authentication-ticket"))
            print(f"{uname:20s} {label}: auth=200 logout={lo.status_code} "
                  f"ticket={t.status_code} header={'yes' if has else 'no'}")
        except Exception as e:
            print(f"{uname:20s} {label}: {type(e).__name__}: {str(e)[:60]}")
    checked += 1
