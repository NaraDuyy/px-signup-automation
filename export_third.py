"""Export 10 more random accounts (excluding the previous 20), and test whether
the ticket call depends on the exit matching the account's creation origin.

For the first two picks it runs the full 3-call exchange over a US exit and a BR
exit, and reports the exit ISP so 'match the origin' can be judged on evidence.
"""
import json
import os
import random
import re

import requests

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
us = [f"http://{user}-geo-us-sess-x{i}-life-600:{pwd}@{host}:{port}" for i in range(4)]
br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]


def load(path):
    rows, seen = [], set()
    for line in open(path, encoding="utf-8", errors="replace"):
        parts = line.rstrip("\n").split(":", 2)
        if len(parts) == 3 and "_|WARNING:" in parts[2]:
            u = parts[0].lower()
            if u in seen:
                continue
            seen.add(u)
            rows.append(parts)
    return rows


prev = set()
for name in ("export_10.txt", "export_10_more.txt"):
    if os.path.exists(name):
        for line in open(name, encoding="utf-8", errors="replace"):
            if line.strip():
                prev.add(line.split(":", 1)[0].lower())
print(f"already exported: {len(prev)}")

glob_rows = load("bypass_result.txt")
glob_names = {r[0].lower() for r in glob_rows}
created_rows = [r for r in load("created.txt") if r[0].lower() not in glob_names]
random.shuffle(created_rows)
candidates = [r for r in glob_rows + created_rows if r[0].lower() not in prev]
print(f"candidates: {len(candidates)}")

picks, i = [], 0
for uname, p, ck in candidates:
    if len(picks) >= 10:
        break
    px = us[i % len(us)]
    i += 1
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": ck},
                         proxies={"http": px, "https": px}, timeout=25)
        ok = r.ok
        uid = r.json().get("id") if ok else None
    except Exception:
        ok, uid = False, None
    if ok:
        picks.append((uname, p, ck, uid))
        tag = "globalized" if uname.lower() in glob_names else "created-only"
        print(f"  {len(picks):2d}. {uname:22s} alive id={uid:12d} [{tag}]")

with open("export_10_third.txt", "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(f"{u}:{p}:{c}" for u, p, c, _ in picks) + ("\n" if picks else ""))
print(f"exported={len(picks)}\n")


def whois(proxy):
    try:
        r = requests.get("https://ipinfo.io/json", proxies={"http": proxy, "https": proxy},
                         timeout=25)
        j = r.json()
        return f"{j.get('ip')} {j.get('country')}/{j.get('city')} {j.get('org')}"
    except Exception as e:
        return f"lookup failed {type(e).__name__}"


def ticket_stage(ck, proxy):
    s = requests.Session()
    s.trust_env = False
    P = {"http": proxy, "https": proxy}
    lo = s.post("https://auth.roblox.com/v2/logout",
                cookies={".ROBLOSECURITY": ck}, timeout=25, proxies=P)
    csrf = lo.headers.get("x-csrf-token")
    if not csrf:
        return f"csrf_{lo.status_code}"
    t = s.post("https://auth.roblox.com/v1/authentication-ticket",
               headers={"rbxauthenticationnegotiation": "1",
                        "referer": "https://www.roblox.com/camel",
                        "Content-Type": "application/json",
                        "x-csrf-token": csrf},
               cookies={".ROBLOSECURITY": ck}, timeout=25, proxies=P)
    tk = t.headers.get("rbx-authentication-ticket")
    if not tk:
        return f"ticket_{t.status_code}"
    rd = s.post("https://auth.roblox.com/v1/authentication-ticket/redeem",
                headers={"rbxauthenticationnegotiation": "1"},
                json={"authenticationTicket": tk}, timeout=25, proxies=P)
    return "ok" if re.search(r"\.ROBLOSECURITY=[^;]+", rd.headers.get("set-cookie", "")) else f"redeem_{rd.status_code}"


print("exit identity:")
print("  US:", whois(us[0]))
print("  BR:", whois(br[0]))

for uname, p, ck, _ in picks[:2]:
    print(f"\n{uname}:")
    print("  via US ->", ticket_stage(ck, us[0]))
    print("  via BR ->", ticket_stage(ck, br[0]))
