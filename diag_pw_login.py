"""Why does ZeroFarm work from BR when our ticket call doesn't?

Hypothesis: ZeroFarm never re-trades a US-born cookie from Brazil. It logs in
with username+password from the box's own IP, so the session is BORN in BR and
the ticket is issued there. Test: password login from BR vs US, then ticket.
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
us = f"http://{user}-geo-us-sess-log1-life-600:{pwd}@{host}:{port}"

accts = []
for line in open("export_10_third.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3:
        accts.append(parts)
print(f"accounts: {len(accts)}")


def pw_login(uname, pw, proxy, label):
    s = requests.Session()
    s.trust_env = False
    P = {"http": proxy, "https": proxy}
    # CSRF
    r0 = s.post("https://auth.roblox.com/v2/login", timeout=30, proxies=P, json={})
    csrf = r0.headers.get("x-csrf-token")
    if not csrf:
        print(f"  {label}: no csrf ({r0.status_code})")
        return
    r = s.post("https://auth.roblox.com/v2/login",
               headers={"x-csrf-token": csrf, "Content-Type": "application/json"},
               json={"ctype": "Username", "cusername": uname, "cpassword": pw,
                     "captchaToken": ""},
               timeout=30, proxies=P)
    ck = next((c.value for c in s.cookies if c.name == ".ROBLOSECURITY"), None)
    body = ""
    try:
        j = r.json()
        body = (j.get("errors") or [{}])[0].get("message", "") if j.get("errors") else "ok"
    except Exception:
        body = r.text[:60]
    print(f"  {label}: login={r.status_code} cookie={'yes' if ck else 'no'} {str(body)[:60]}")
    if not ck:
        return
    # now the ticket with the freshly born session, same proxy
    t = s.post("https://auth.roblox.com/v1/authentication-ticket",
               headers={"rbxauthenticationnegotiation": "1",
                        "referer": "https://www.roblox.com/camel",
                        "Content-Type": "application/json",
                        "x-csrf-token": csrf},
               cookies={".ROBLOSECURITY": ck}, timeout=30, proxies=P)
    print(f"  {label}: ticket={t.status_code} header={'yes' if t.headers.get('rbx-authentication-ticket') else 'no'}")


for uname, pw, _ in accts[:2]:
    print(f"\n{uname}:")
    pw_login(uname, pw, br[0], "BR")
    pw_login(uname, pw, us,   "US")
