"""Per account, up to 5 attempts:
  launch client -> wait for challenge -> OS press-and-hold ->
  check log: joined / still challenged / error (529 etc.)
  error  -> kill + relaunch (rejoin), keep going
  joined -> next account
"""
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
MAX_ATTEMPTS = 5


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


def kill_client():
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force"],
                   capture_output=True)


def newest_log():
    files = sorted(LOGS.glob("*.log"), key=lambda p: p.stat().st_mtime, reverse=True)
    return files[0] if files else None


def tail_text(path, maxlen=200000):
    try:
        return path.read_text(encoding="utf-8", errors="replace")[-maxlen:]
    except Exception:
        return ""


def state_since(path, marker="", ts=None):
    txt = tail_text(path)
    if marker:
        txt = txt.split(marker)[-1]
    joined = "game_join_loadtime" in txt
    challenge = "challengeDisplayed" in txt
    err = "status:529" in txt or "status: 529" in txt
    return joined, challenge, err


def main():
    accs = [l.strip() for l in (HERE / "accounts.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    results = {}
    for line in accs:
        user, pwd, ck = line.split(":", 2)
        kill_client(); time.sleep(2)
        outcome = "no-ticket"
        for attempt in range(1, MAX_ATTEMPTS + 1):
            p = launch(ck)
            if not p:
                break
            time.sleep(14)
            log = newest_log()
            marker = "NewWebView2Browser" if log else ""
            # hold, nudging a little each attempt
            off = (attempt - 1) * 35
            subprocess.run([PY, str(HERE / "hold_button.py"), "7"], capture_output=True,
                           env=dict(os.environ, HOLD_DX=str(off)))
            time.sleep(6)
            joined, challenge, err = state_since(newest_log() or log, marker if attempt > 1 else "")
            print(f"{user[:16]:17s} attempt {attempt}: joined={joined} challenge={challenge} err529={err}", flush=True)
            if joined:
                outcome = f"joined@{attempt}"
                break
            if err:
                outcome = f"err529@{attempt}"
            kill_client(); time.sleep(2)
        results[user] = outcome
        print(f"{user[:16]:17s} => {outcome}", flush=True)
    print("\nSUMMARY")
    for u, r in results.items():
        print(f"  {u[:18]:19s} {r}")


if __name__ == "__main__":
    main()
