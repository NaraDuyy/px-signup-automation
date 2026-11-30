"""Globalize ten accounts that still have LIVE cookies, through BR exits.

created.txt can hold pre-rotation cookies (a globalize rotates them), so each
candidate is probed first; only a 200 from /users/authenticated is worth
globalizing. Successful rotations are recorded in bypass_result.txt.
"""
import json
import re
import sys
import time

import requests

NEED = int(sys.argv[1]) if len(sys.argv) > 1 else 10
MAX_TRIES = NEED * 4

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]
if not br:
    raise SystemExit("no BR proxies")

accts = []
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        accts.append(parts)
accts.reverse()  # newest first


def alive(ck, proxy):
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": ck},
                         proxies={"http": proxy, "https": proxy}, timeout=25)
        return r.json().get("name") if r.ok else None
    except Exception:
        return None


def globalize(ck, proxy):
    s = requests.Session()
    s.cookies.set(".ROBLOSECURITY", ck, domain=".roblox.com")
    s.proxies = {"http": proxy, "https": proxy}
    lo = s.post("https://auth.roblox.com/v2/logout", timeout=25)
    csrf = lo.headers.get("x-csrf-token", "")
    if not csrf:
        return None, f"no_csrf_{lo.status_code}"
    t = s.post("https://auth.roblox.com/v1/authentication-ticket",
               headers={"rbxauthenticationnegotiation": "1",
                        "referer": "https://www.roblox.com/camel",
                        "Content-Type": "application/json",
                        "x-csrf-token": csrf},
               json={}, timeout=25)
    if t.status_code != 200:
        return None, f"ticket_{t.status_code}"
    ticket = t.headers.get("rbx-authentication-ticket")
    if not ticket:
        return None, "no_ticket_header"
    r = s.post("https://auth.roblox.com/v1/authentication-ticket/redeem",
               json={"authenticationTicket": ticket}, timeout=25)
    for c in s.cookies:
        if c.name == ".ROBLOSECURITY" and len(c.value) > 200:
            return c.value, "ok"
    return None, f"redeem_{r.status_code}"


ok = 0
stale = 0
tried = 0
for i, (user, pwd, ck) in enumerate(accts):
    if ok >= NEED or tried >= MAX_TRIES:
        break
    tried += 1
    px = br[i % len(br)]
    who = alive(ck, px)
    if not who:
        stale += 1
        continue
    new, stage = globalize(ck, px)
    if new:
        with open("bypass_result.txt", "a", encoding="utf-8") as f:
            f.write(f"{user}:{pwd}:{new}\n")
        with open("bypass_at.jsonl", "a", encoding="utf-8") as f:
            f.write(json.dumps({"user": user, "ts": time.time(), "src": "api-br"}) + "\n")
        ok += 1
        print(f"  OK   {user:22s} BR  (cookie rotated, {len(new)} chars)")
    else:
        print(f"  FAIL {user:22s} {stage}")

print(f"\nBR globalize: ok={ok} stale_cookies={stale} probed={tried}")
