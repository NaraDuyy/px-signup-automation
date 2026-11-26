"""For each account: launch the client, wait for the challenge, do an OS
press-and-hold on the window, then report whether the game joined."""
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

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
PY = sys.executable
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
PLACE = "920587237"
LOGS = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "logs"
ROOTS = [pathlib.Path(r"C:/Program Files/Roblox/Versions"),
         pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"]


def exe_path():
    cands = []
    for r in ROOTS:
        cands += list(r.glob("version-*/RobloxPlayerBeta.exe"))
    cands.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return cands[0]


def ticket(ck):
    s = requests.Session(); s.trust_env = False
    r0 = s.post("https://auth.roblox.com/v2/logout",
                cookies={".ROBLOSECURITY": ck}, timeout=30)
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


def newest_log():
    files = sorted(LOGS.glob("*.log"), key=lambda p: p.stat().st_mtime, reverse=True)
    return files[0] if files else None


def kill_client():
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force"],
                   capture_output=True)


def main():
    accs = [l.strip() for l in (HERE / "accounts.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    print(f"accounts: {len(accs)}")
    for line in accs:
        user, pwd, ck = line.split(":", 2)
        kill_client()
        time.sleep(2)
        before = newest_log()
        p = launch(ck)
        if not p:
            print(f"{user[:16]:17s} ticket=FAIL")
            continue
        time.sleep(16)
        subprocess.run([PY, str(HERE / "hold_button.py"), "7"], capture_output=True)
        time.sleep(12)
        after = newest_log()
        txt = after.read_text(encoding="utf-8", errors="replace") if after else ""
        joined = "game_join_loadtime" in txt
        challenged = "challengedByGcs" in txt
        alive = p.poll() is None
        print(f"{user[:16]:17s} joined={joined} challenged={challenged} alive={alive} log={after.name[:24] if after else '-'}")
        kill_client()
        time.sleep(2)


if __name__ == "__main__":
    main()
