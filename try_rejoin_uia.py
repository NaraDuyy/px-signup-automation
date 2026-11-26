"""Per account, up to N rejoins:
   launch -> UIA hold until the button disappears -> check verdict
   joined   -> success
   failed   -> kill client, relaunch (this re-arms the challenge), repeat
"""
import json
import os
import pathlib
import random
import subprocess
import sys
import time
import urllib.parse

import requests

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
PY = sys.executable
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
PLACE = "920587237"
LOGS = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "logs"
ROOTS = [pathlib.Path(r"C:/Program Files/Roblox/Versions"),
         pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"]
MAX_REJOINS = 5


def exe_path():
    c = []
    for r in ROOTS:
        c += list(r.glob("version-*/RobloxPlayerBeta.exe"))
    c.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return c[0]


def ticket(ck):
    s = requests.Session(); s.trust_env = False
    r0 = s.post("https://auth.roblox.com/v2/logout", cookies={".ROBLOSECURITY": ck}, timeout=30)
    csrf = r0.headers.get("x-csrf-token")
    if not csrf:
        return None
    r = s.post("https://auth.roblox.com/v1/authentication-ticket",
               headers={"rbxauthenticationnegotiation": "1",
                        "referer": "https://www.roblox.com/camel",
                        "Content-Type": "application/json",
                        "x-csrf-token": csrf, "User-Agent": UA},
               cookies={".ROBLOSECURITY": ck}, timeout=30)
    return r.headers.get("rbx-authentication-ticket")


def launch(ck):
    tk = ticket(ck)
    if not tk:
        return None
    btid = random.randint(10**14, 10**15)
    launcher = ("https://assetgame.roblox.com/game/PlaceLauncher.ashx?request=RequestGame"
                f"&placeId={PLACE}&isPlayTogetherGame=false&browserTrackerId={btid}")
    url = ("roblox-player:1+launchmode:play+gameinfo:" + tk +
           "+launchtime:" + str(int(time.time() * 1000)) +
           "+placelauncherurl:" + urllib.parse.quote(launcher, safe="") +
           "+browsertrackerid:" + str(btid) +
           "+robloxLocale:en_us+gameLocale:en_us+channel:+LaunchExp:InApp")
    return subprocess.Popen([str(exe_path()), url])


def kill_client():
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force"],
                   capture_output=True)


def newest_log():
    f = sorted(LOGS.glob("*.log"), key=lambda p: p.stat().st_mtime, reverse=True)
    return f[0] if f else None


def read(path):
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except Exception:
        return ""


def main():
    accs = [l.strip() for l in (HERE / "accounts.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    summary = {}
    for line in accs:
        user, pwd, ck = line.split(":", 2)
        kill_client(); time.sleep(2)
        res = "no-ticket"
        for attempt in range(1, MAX_REJOINS + 1):
            before = newest_log()
            p = launch(ck)
            if not p:
                break
            time.sleep(10)
            h = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                                "-File", str(HERE / "uia_hold_gone.ps1")],
                               capture_output=True, text=True)
            held = "disappeared=True" in (h.stdout or "")
            time.sleep(8)
            log = newest_log()
            txt = read(log) if log else ""
            joined = "game_join_loadtime" in txt
            invalid = "challengeInvalidated" in txt
            err = ""
            for ln in (txt or "").splitlines()[::-1]:
                if any(k in ln for k in ("status:4", "status:5", "status: 4", "status: 5",
                                         "challengeInvalidated", "Error [", "moderated")):
                    err = ln.split(",6,")[-1][:150] if ",6," in ln else ln[:150]
                    break
            print(f"{user[:14]:15s} rejoin {attempt}: held={held} joined={joined} invalidated={invalid} | {err}", flush=True)
            if joined:
                res = f"joined@{attempt}"
                break
            res = "exhausted" if attempt == MAX_REJOINS else "retrying"
            kill_client(); time.sleep(3)
        summary[user] = res
        print(f"{user[:14]:15s} => {res}", flush=True)
    print("\nSUMMARY")
    for u, r in summary.items():
        print(f"  {u[:18]:19s} {r}")


if __name__ == "__main__":
    main()
