"""Fetch one live signup challenge and decode what PX is actually asking for.

A single unauthenticated POST through the host's own proxy. Costs nothing, creates
no account; it only reads the rblx-challenge-* response headers.
"""
import base64
import json
import random
import string
import sys

import requests

PROXY = "http://127.0.0.1:8898"
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36")

s = requests.Session()
s.trust_env = False
s.proxies = {"http": PROXY, "https": PROXY}
s.headers.update({"User-Agent": UA, "Accept-Language": "en-US,en;q=0.9"})

r0 = s.get("https://www.roblox.com/createaccount", timeout=45)
csrf = r0.headers.get("x-csrf-token", "")
print("get", r0.status_code, "csrf", bool(csrf), "cookies", sorted(s.cookies.keys()))

u = "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(12))
body = {
    "username": "zq" + u,
    "password": "Aa1!" + u,
    "birthday": "1991-01-01T00:00:00.000Z",
    "gender": 2,
    "isTosAgreed": True,
}
r = s.post("https://auth.roblox.com/v2/signup", json=body, timeout=60,
           headers={"X-CSRF-TOKEN": csrf, "Origin": "https://www.roblox.com",
                    "Referer": "https://www.roblox.com/createaccount",
                    "Content-Type": "application/json"})
if not csrf or "Token Validation" in r.text:
    csrf = r.headers.get("x-csrf-token", "") or csrf
    print("csrf2", bool(csrf), "status1", r.status_code)
    r = s.post("https://auth.roblox.com/v2/signup", json=body, timeout=60,
               headers={"X-CSRF-TOKEN": csrf, "Origin": "https://www.roblox.com",
                        "Referer": "https://www.roblox.com/createaccount",
                        "Content-Type": "application/json"})
print("post", r.status_code)
for k, v in r.headers.items():
    if "challenge" in k.lower() or k.lower().startswith("rblx-"):
        print(f"H {k}: {v[:300]}")
meta = r.headers.get("rblx-challenge-metadata", "")
if meta:
    pad = meta + "=" * (-len(meta) % 4)
    for enc in ("base64", "base64url"):
        try:
            raw = base64.urlsafe_b64decode(pad) if enc == "base64url" else base64.b64decode(pad)
            print("DECODED:", raw.decode("utf-8", "replace")[:1200])
            break
        except Exception as e:
            print("decode fail", enc, type(e).__name__)
else:
    print("no rblx-challenge-metadata header")
print("BODY:", r.text[:600])
