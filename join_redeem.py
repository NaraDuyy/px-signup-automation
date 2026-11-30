"""Mint a ticket, then redeem it exactly like the client does and read the body.

The client log showed a 403 from /v1/authentication-ticket/redeem with a 53-byte
body. This reproduces that call directly so we can see the message instead of
guessing what the gate wants.
"""
import json
import pathlib
import sys

import requests

HERE = pathlib.Path(__file__).resolve().parent
TEST = pathlib.Path(r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado"
                    r"\captcha_v2_accounts_2026_11_28.txt")
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")

idx = int(sys.argv[1]) if len(sys.argv) > 1 else 0
acct = [l.strip() for l in TEST.read_text(encoding="utf-8").splitlines() if l.strip()][idx]
user, pw, ck = acct.split(":", 2)

lines = [l.strip() for l in (HERE / "proxy_live.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
p = lines[idx % len(lines)].split(":")
from urllib.parse import quote
px = "http://%s:%s@%s:%s" % (quote(p[2], safe=""), quote(":".join(p[3:]), safe=""), p[0], p[1])
P = {"http": px, "https": px}

s = requests.Session()
s.trust_env = False
H = {"Cookie": ".ROBLOSECURITY=" + ck, "User-Agent": UA,
     "Content-Type": "application/json", "Origin": "https://www.roblox.com",
     "Referer": "https://www.roblox.com/"}
r0 = s.post("https://auth.roblox.com/v2/logout", headers=H, proxies=P, timeout=30)
csrf = r0.headers.get("x-csrf-token")
print("csrf:", r0.status_code, bool(csrf))

r1 = s.post("https://auth.roblox.com/v1/authentication-ticket",
            headers={**H, "rbxauthenticationnegotiation": "1",
                     "referer": "https://www.roblox.com/camel",
                     "x-csrf-token": csrf or ""},
            proxies=P, timeout=30)
ticket = r1.headers.get("rbx-authentication-ticket")
print("ticket:", r1.status_code, "len", len(ticket or ""))

r2 = s.post("https://auth.roblox.com/v1/authentication-ticket/redeem",
            headers={**H, "rbxauthenticationnegotiation": "1",
                     "referer": "https://www.roblox.com/camel",
                     "x-csrf-token": csrf or ""},
            json={"authenticationTicket": ticket}, proxies=P, timeout=30)
print("redeem:", r2.status_code, "bytes", len(r2.content))
print("body:", (r2.text or "")[:300])
print("set-cookie names:", [c.name for c in r2.cookies])
