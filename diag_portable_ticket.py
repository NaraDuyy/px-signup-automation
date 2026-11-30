"""Mint in the US, redeem in Brazil — is the ticket portable across countries?

If a US-minted ticket can be redeemed from a BR IP and yields a working cookie,
then the only geo-bound step is MINTING, and a farm can mint in one country and
play in another. That would explain BR boxes running US-born accounts.
"""
import re

import requests

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]
src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
us = [f"http://{user}-geo-us-sess-rd{i}-life-600:{pwd}@{host}:{port}" for i in range(3)]

rows = []
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        rows.append(parts)

ck = uname = None
for u, p, c in reversed(rows[-40:]):
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": c},
                         proxies={"http": us[0], "https": us[0]}, timeout=15)
        if r.ok:
            ck, uname = c, u
            break
    except Exception:
        continue
if not ck:
    raise SystemExit("no live cookie")
print("account:", uname)


def mint(ck, proxy):
    s = requests.Session()
    s.trust_env = False
    P = {"http": proxy, "https": proxy}
    lo = s.post("https://auth.roblox.com/v2/logout",
                cookies={".ROBLOSECURITY": ck}, timeout=20, proxies=P)
    csrf = lo.headers.get("x-csrf-token")
    if not csrf:
        return None, f"csrf_{lo.status_code}"
    t = s.post("https://auth.roblox.com/v1/authentication-ticket",
               headers={"rbxauthenticationnegotiation": "1",
                        "referer": "https://www.roblox.com/camel",
                        "Content-Type": "application/json",
                        "x-csrf-token": csrf},
               cookies={".ROBLOSECURITY": ck}, timeout=20, proxies=P)
    tk = t.headers.get("rbx-authentication-ticket")
    return (tk, "ok") if tk else (None, f"ticket_{t.status_code}")


def redeem(ticket, proxy):
    s = requests.Session()
    s.trust_env = False
    P = {"http": proxy, "https": proxy}
    r = s.post("https://auth.roblox.com/v1/authentication-ticket/redeem",
               headers={"rbxauthenticationnegotiation": "1"},
               json={"authenticationTicket": ticket}, timeout=20, proxies=P)
    m = re.search(r"\.ROBLOSECURITY=([^;]+)", r.headers.get("set-cookie", ""))
    return (m.group(1), "ok") if m else (None, f"redeem_{r.status_code}")


ticket, stage = mint(ck, us[1])
print(f"1. mint via US      : {stage}")
if not ticket:
    raise SystemExit("cannot proceed")

new, stage2 = redeem(ticket, br[0])
print(f"2. redeem via BR    : {stage2}")
if not new:
    raise SystemExit("ticket not portable")
print(f"   new cookie len   : {len(new)}")

r = requests.get("https://users.roblox.com/v1/users/authenticated",
                 cookies={".ROBLOSECURITY": new},
                 proxies={"http": br[0], "https": br[0]}, timeout=25)
print(f"3. auth with new cookie via BR: {r.status_code} "
      f"{r.json().get('name') if r.ok else ''}")

tk2, stage3 = mint(new, br[1] if len(br) > 1 else br[0])
print(f"4. mint via BR with BR-redeemed cookie: {stage3}")
