"""Does the CSRF token come back through a BR exit, or does the proxy strip it?"""
import re

import requests

br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]
src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
us = f"http://{user}-geo-us-sess-csrf1-life-300:{pwd}@{host}:{port}"

ck = None
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        ck = parts[2]
        uname = parts[0]

print("account:", uname)
for label, px in (("BR", br[0]), ("US", us)):
    s = requests.Session()
    s.cookies.set(".ROBLOSECURITY", ck, domain=".roblox.com")
    s.proxies = {"http": px, "https": px}
    try:
        a = s.get("https://users.roblox.com/v1/users/authenticated", timeout=30)
        print(f"  {label} auth: {a.status_code}")
        lo = s.post("https://auth.roblox.com/v2/logout", timeout=30)
        names = [h for h in lo.headers.keys()]
        tok = lo.headers.get("x-csrf-token")
        print(f"  {label} logout: {lo.status_code} csrf={'yes:' + tok[:8] if tok else 'MISSING'}")
        print(f"  {label} headers: {names}")
    except Exception as e:
        print(f"  {label} EXC {type(e).__name__}: {str(e)[:100]}")
