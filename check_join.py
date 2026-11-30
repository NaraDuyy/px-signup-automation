"""Verify a join: is the client running, and does Roblox report the account
in-game (presence) for the place we asked for?"""
import json
import re
import sys

import requests

USER_ID = int(sys.argv[1]) if len(sys.argv) > 1 else 0
NAME = sys.argv[2] if len(sys.argv) > 2 else ""

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
pool = [f"http://{user}-geo-us-sess-pr{i}-life-600:{pwd}@{host}:{port}"
        for i in range(2)]

ck = None
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and parts[0] == NAME and "_|WARNING:" in parts[2]:
        ck = parts[2]
if not ck and NAME:
    for line in open("bypass_result.txt", encoding="utf-8", errors="replace"):
        parts = line.rstrip("\n").split(":", 2)
        if len(parts) == 3 and parts[0] == NAME and "_|WARNING:" in parts[2]:
            ck = parts[2]
if not ck:
    raise SystemExit("no cookie for " + NAME)

s = requests.Session()
s.trust_env = False
P = {"http": pool[0], "https": pool[0]}
s.cookies.set(".ROBLOSECURITY", ck, domain=".roblox.com")
r0 = s.post("https://presence.roblox.com/v1/presence/users",
            json={"userIds": [USER_ID]}, timeout=25, proxies=P)
csrf = r0.headers.get("x-csrf-token")
if csrf:
    r0 = s.post("https://presence.roblox.com/v1/presence/users",
                headers={"x-csrf-token": csrf},
                json={"userIds": [USER_ID]}, timeout=25, proxies=P)
print("presence http:", r0.status_code)
try:
    d = r0.json()
    for p in d.get("userPresences", []):
        print("  type=", p.get("userPresenceType"), "place=", p.get("placeId"),
              "game=", p.get("lastLocation"), "universe=", p.get("universeId"))
except Exception:
    print("  body:", r0.text[:150])
