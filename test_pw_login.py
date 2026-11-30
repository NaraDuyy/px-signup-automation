"""Can we create a session born on THIS host (so mint and redeem share an IP)?

Tries the login payload shapes, then — if a cookie comes back — mints a ticket
from the same IP. If both work, the client can join here without any proxy.
"""
import json

import requests

UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/141.0.0.0 Safari/537.36 Edg/141.0.0.0")

acct = None
for line in open("created.txt", encoding="utf-8", errors="replace"):
    p = line.rstrip("\n").split(":", 2)
    if len(p) == 3 and "_|WARNING:" in p[2]:
        acct = p
for line in list(open("created.txt", encoding="utf-8", errors="replace"))[-5:]:
    p = line.rstrip("\n").split(":", 2)
    if len(p) == 3:
        acct = p
uname, pw = acct[0], acct[1]
print("account:", uname, "| password_len:", len(pw))

shapes = [
    ("json cusername", {"ctype": "Username", "cusername": uname, "cpassword": pw, "captchaToken": ""}),
    ("json username", {"ctype": "Username", "username": uname, "password": pw}),
    ("json value", {"ctype": "Username", "cvalue": uname, "cpassword": pw}),
]
for label, body in shapes:
    s = requests.Session()
    s.trust_env = False
    s.headers.update({"User-Agent": UA})
    r0 = s.post("https://auth.roblox.com/v2/login", json={}, timeout=25)
    csrf = r0.headers.get("x-csrf-token")
    if not csrf:
        print(f"  {label:16s}: no csrf ({r0.status_code})")
        continue
    r = s.post("https://auth.roblox.com/v2/login",
               headers={"x-csrf-token": csrf, "Content-Type": "application/json"},
               json=body, timeout=25)
    ck = next((c.value for c in s.cookies if c.name == ".ROBLOSECURITY"), None)
    msg = ""
    try:
        j = r.json()
        errs = j.get("errors") or []
        msg = errs[0].get("message", "") if errs else "ok"
        if not errs:
            msg = "logged-in user=" + str(j.get("user", {}).get("name"))
    except Exception:
        msg = r.text[:80]
    print(f"  {label:16s}: {r.status_code} cookie={'YES' if ck else 'no'} {msg[:80]}")
    if ck:
        t = s.post("https://auth.roblox.com/v1/authentication-ticket",
                   headers={"rbxauthenticationnegotiation": "1",
                            "referer": "https://www.roblox.com/camel",
                            "Content-Type": "application/json",
                            "x-csrf-token": csrf},
                   cookies={".ROBLOSECURITY": ck}, timeout=25)
        print(f"  -> ticket from this host: {t.status_code} "
              f"header={'YES' if t.headers.get('rbx-authentication-ticket') else 'no'}")
        break
