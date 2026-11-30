"""Can we request a server join server-side, with no browser and no client?

Calls the PlaceLauncher the deep link points at, with the account's cookie, and
reports the server assignment (jobId) if one is returned.
"""
import re

import requests

PLACE = 920587237  # Adopt Me
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/141.0.0.0 Safari/537.36 Edg/141.0.0.0")

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
pool = [f"http://{user}-geo-us-sess-pl{i}-life-600:{pwd}@{host}:{port}"
        for i in range(3)]

rows = []
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        rows.append(parts)

ck = uname = None
for u, p, c in reversed(rows[-30:]):
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": c},
                         proxies={"http": pool[0], "https": pool[0]}, timeout=20)
        if r.ok:
            ck, uname = c, u
            break
    except Exception:
        continue
if not ck:
    raise SystemExit("no live cookie")
print("account:", uname)

for base in ("https://assetgame.roblox.com/game/PlaceLauncher.ashx",
             "https://www.roblox.com/Game/PlaceLauncher.ashx"):
    params = {"request": "RequestGame", "placeId": PLACE,
              "isPlayTogetherGame": "false", "browserTrackerId": "147062882894"}
    try:
        r = requests.get(base, params=params, headers={"User-Agent": UA,
                         "Referer": "https://www.roblox.com/", "Origin": "https://www.roblox.com"},
                         cookies={".ROBLOSECURITY": ck}, timeout=25,
                         proxies={"http": pool[1], "https": pool[1]})
        body = r.text[:220].replace("\n", " ")
        job = re.search(r'"jobId"\s*:\s*"([^"]+)"', r.text)
        print(f"{base.split('/')[2]:22s} {r.status_code} job={job.group(1) if job else 'none'}")
        print(f"   {body[:180]}")
    except Exception as e:
        print(f"{base.split('/')[2]:22s} {type(e).__name__}: {str(e)[:60]}")
