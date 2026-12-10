"""Dump the complete raw response to a signup POST made with freshly minted cookies.

One minted arm only. Prints every response header, the raw body, and the fully
decoded rblx-challenge-metadata JSON so the exact refusal is on record.
No cookie or credential value is printed - names only.
"""
import base64
import json
import pathlib
import random
import string
import sys
import time

import requests

sys.path.insert(0, r"C:\px-signup")
from px_solver import load_env, solve_px  # noqa: E402

load_env()
URL = "https://www.roblox.com/createaccount"
PX_APP = "PXbf8PROpW"
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36")

lines = [l.strip() for l in pathlib.Path(r"C:\px-signup\proxy.txt").read_text(
    encoding="utf-8").splitlines() if l.strip()]
proxy = random.choice(lines)

out = solve_px("solvehub", URL, proxy, "", PX_APP)
print("mint cookies:", sorted(out.get("cookies") or {}))

s = requests.Session()
s.trust_env = False
s.proxies = {"http": proxy, "https": proxy}
s.headers.update({"User-Agent": out.get("user_agent") or UA,
                  "Accept-Language": "en-US,en;q=0.9"})
for k, v in (out.get("cookies") or {}).items():
    s.cookies.set(k, v, domain=".roblox.com")

s.get(URL, timeout=45)
print("outgoing cookie names:", sorted(c.name for c in s.cookies))

u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(12))
body = {"username": u, "password": "Aa1!" + u,
        "birthday": "1991-01-01T00:00:00.000Z", "gender": 2, "isTosAgreed": True}
hdr = {"Origin": "https://www.roblox.com", "Referer": URL, "Content-Type": "application/json"}

r = s.post("https://auth.roblox.com/v2/signup", json=body, headers=hdr, timeout=60)
if r.status_code == 403 and "Token Validation" in r.text:
    hdr["X-CSRF-TOKEN"] = r.headers.get("x-csrf-token", "")
    r = s.post("https://auth.roblox.com/v2/signup", json=body, headers=hdr, timeout=60)

print("\n=== RESPONSE")
print("status:", r.status_code, r.reason)
print("--- all headers")
for k, v in r.headers.items():
    if k.lower() in ("set-cookie", "authorization"):
        print(f"  {k}: <elided>")
    else:
        print(f"  {k}: {v[:400]}")
print("--- body")
print(r.text[:1200])

meta = r.headers.get("rblx-challenge-metadata", "")
if meta:
    pad = meta + "=" * (-len(meta) % 4)
    raw = base64.urlsafe_b64decode(pad)
    print("--- decoded rblx-challenge-metadata")
    print(json.dumps(json.loads(raw.decode("utf-8", "replace")), indent=2))
