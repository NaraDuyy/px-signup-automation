"""Launch the local Roblox client with an auth ticket (skips the web join captcha).

Reads user:pwd:cookie from an account file (path in ACCT_FILE), gets an
authentication ticket, then opens roblox-player:// with a PlaceLauncher URL.

Never prints the cookie or the ticket.
"""
import base64
import json
import os
import pathlib
import random
import re
import subprocess
import sys
import time
import urllib.parse

import requests

UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
PLACE = sys.argv[1] if len(sys.argv) > 1 else "920587237"
ACCT = pathlib.Path(os.environ.get("ACCT_FILE", "acct.txt"))

line = ACCT.read_text(encoding="utf-8").strip().split(":", 2)
if len(line) != 3:
    raise SystemExit("bad account file")
user, pwd, ck = line

PX = os.environ.get("PROXY", "").strip()
P = {"http": PX, "https": PX} if PX else None
print("proxy:", "BR" if PX else "DIRECT")
s = requests.Session(); s.trust_env = False
H = {"Cookie": ".ROBLOSECURITY=" + ck, "User-Agent": UA, "Accept": "application/json",
     "Content-Type": "application/json", "Origin": "https://www.roblox.com",
     "Referer": "https://www.roblox.com/"}
r0 = s.post("https://auth.roblox.com/v2/logout", headers={"Cookie": H["Cookie"], "User-Agent": UA}, proxies=P, timeout=30)
csrf = r0.headers.get("x-csrf-token")
print("csrf:", r0.status_code, bool(csrf))
if csrf:
    H["X-CSRF-TOKEN"] = csrf

# who are we?
ra = s.get("https://users.roblox.com/v1/users/authenticated",
           headers={"Cookie": H["Cookie"], "User-Agent": UA}, proxies=P, timeout=30)
print("authenticated:", ra.status_code, (ra.json().get("name") if ra.status_code == 200 else ""))

r = s.post("https://auth.roblox.com/v1/authentication-ticket",
           headers={"rbxauthenticationnegotiation": "1",
                    "referer": "https://www.roblox.com/camel",
                    "Content-Type": "application/json",
                    "x-csrf-token": csrf or "",
                    "User-Agent": UA},
           cookies={".ROBLOSECURITY": ck}, proxies=P, timeout=30)
ticket = r.headers.get("rbx-authentication-ticket")
print("ticket:", r.status_code, "got:", bool(ticket), "len:", len(ticket or ""))
if not ticket:
    raise SystemExit("no ticket")

btid = random.randint(10**14, 10**15)
launcher = ("https://assetgame.roblox.com/game/PlaceLauncher.ashx?request=RequestGame"
            f"&placeId={PLACE}&isPlayTogetherGame=false&browserTrackerId={btid}")
url = ("roblox-player:1+launchmode:play+gameinfo:" + ticket +
       "+launchtime:" + str(int(time.time() * 1000)) +
       "+placelauncherurl:" + urllib.parse.quote(launcher, safe="") +
       "+browsertrackerid:" + str(btid) +
       "+robloxLocale:en_us+gameLocale:en_us+channel:+LaunchExp:InApp")

exe = None
roots = [pathlib.Path(r"C:/Program Files/Roblox/Versions"),
         pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"]
cands = []
for r in roots:
    cands += list(r.glob("version-*/RobloxPlayerBeta.exe"))
cands.sort(key=lambda p: p.stat().st_mtime, reverse=True)
exe = cands[0] if cands else None
print("client:", exe.name if exe else "NOT FOUND")

before = {p.pid for p in []}
proc = subprocess.Popen([str(exe), url], close_fds=True)
print("launched pid:", proc.pid)

logs = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "logs"
newest = None
for _ in range(40):
    time.sleep(3)
    if logs.exists():
        files = sorted(logs.glob("*.log"), key=lambda p: p.stat().st_mtime, reverse=True)
        if files:
            newest = files[0]
            break
print("log:", newest.name if newest else "none")
time.sleep(25)
if newest:
    txt = newest.read_text(encoding="utf-8", errors="replace")
    keys = [l for l in txt.splitlines() if re.search(r"[Jj]oin|GameJoin|PlaceLauncher|error|Error|disconnect", l)]
    for l in keys[-12:]:
        print("  ", l[:160])
print("client alive:", proc.poll() is None)
