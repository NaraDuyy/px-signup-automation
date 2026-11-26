"""Diagnose one account: exactly what Roblox returns at each step."""
import json
import pathlib
import sys

import requests

UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
user = sys.argv[1]
acc = pathlib.Path("accounts_all.txt")
alt = pathlib.Path("acct16.txt")
line = None
for f in (acc, alt):
    if not f.exists():
        continue
    for l in f.read_text(encoding="utf-8").splitlines():
        if l.strip() and l.split(":", 1)[0].lower() == user.lower():
            line = l.strip()
            break
    if line:
        break
if not line:
    raise SystemExit("account not found in local lists")
u, p, ck = line.split(":", 2)

s = requests.Session(); s.trust_env = False
H = {"Cookie": ".ROBLOSECURITY=" + ck, "User-Agent": UA, "Accept": "application/json",
     "Content-Type": "application/json", "Origin": "https://www.roblox.com"}

r = s.get("https://users.roblox.com/v1/users/authenticated",
          headers={"Cookie": H["Cookie"], "User-Agent": UA}, timeout=25)
print("authenticated:", r.status_code, (r.text or "")[:160].replace("\n", " "))

r0 = s.post("https://auth.roblox.com/v2/logout", headers={"Cookie": H["Cookie"], "User-Agent": UA}, timeout=25)
csrf = r0.headers.get("x-csrf-token")
print("csrf:", r0.status_code, bool(csrf))
if csrf:
    H["X-CSRF-TOKEN"] = csrf
    rt = s.post("https://auth.roblox.com/v1/authentication-ticket",
                headers={"rbxauthenticationnegotiation": "1",
                         "referer": "https://www.roblox.com/camel",
                         "Content-Type": "application/json",
                         "x-csrf-token": csrf, "User-Agent": UA},
                cookies={".ROBLOSECURITY": ck}, timeout=25)
    tk = rt.headers.get("rbx-authentication-ticket")
    print("ticket:", rt.status_code, bool(tk))
    if tk:
        rr = s.post("https://auth.roblox.com/v1/authentication-ticket/redeem",
                    headers={"rbxauthenticationnegotiation": "1", "User-Agent": UA},
                    json={"authenticationTicket": tk}, timeout=25)
        print("redeem:", rr.status_code, (rr.text or "")[:160].replace("\n", " "))

    rj = s.post("https://gamejoin.roblox.com/v1/join-game", headers=H,
                json={"placeId": 920587237}, timeout=25)
    print("join-game:", rj.status_code, "challenge:", rj.headers.get("rblx-challenge-type"),
          (rj.text or "")[:160].replace("\n", " "))

ru = s.get(f"https://users.roblox.com/v1/users/{'0'}", timeout=1) if False else None
# account status / moderation info
ri = s.get("https://users.roblox.com/v1/users/authenticated",
           headers={"Cookie": H["Cookie"], "User-Agent": UA}, timeout=25)
if ri.status_code == 200:
    uid = ri.json().get("id")
    rd = s.get(f"https://users.roblox.com/v1/users/{uid}", timeout=25)
    print("user record:", rd.status_code, (rd.text or "")[:200].replace("\n", " "))
