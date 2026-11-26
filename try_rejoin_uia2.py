"""Corrected rejoin runner:
  - clears stale _px3/_pxvid/pxcts from the client's WebView2 cookie DB before every launch
  - humanised UIA press-and-hold
  - waits for a verdict (joined / challengeInvalidated) instead of guessing
"""
import os
import pathlib
import random
import shutil
import sqlite3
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
WVC = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox/UniversalApp/WebView2/EBWebView/Default/Network/Cookies"
MAX_REJOINS = 5
PXV = ("_px3", "_pxvid", "pxcts")


def exe_path():
    c = []
    for r in ROOTS:
        c += list(r.glob("version-*/RobloxPlayerBeta.exe"))
    c.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return c[0]


def clear_px():
    try:
        con = sqlite3.connect(str(WVC), timeout=10)
        cur = con.cursor()
        n = cur.execute(
            "DELETE FROM cookies WHERE host_key='.roblox.com' AND name IN (?,?,?)", PXV).rowcount
        con.commit(); con.close()
        return n
    except Exception as e:
        return f"err:{type(e).__name__}"


def installer_busy():
    r = subprocess.run(["powershell", "-NoProfile", "-Command",
                        "@(Get-Process RobloxPlayerInstaller -ErrorAction SilentlyContinue).Count"],
                       capture_output=True, text=True)
    try:
        return int((r.stdout or "0").strip().splitlines()[-1]) > 0
    except Exception:
        return False


def ticket(ck):
    s = requests.Session(); s.trust_env = False
    r0 = s.post("https://auth.roblox.com/v2/logout", cookies={".ROBLOSECURITY": ck}, timeout=30)
    csrf = r0.headers.get("x-csrf-token")
    if not csrf:
        return None, f"csrf_{r0.status_code}"
    r = s.post("https://auth.roblox.com/v1/authentication-ticket",
               headers={"rbxauthenticationnegotiation": "1",
                        "referer": "https://www.roblox.com/camel",
                        "Content-Type": "application/json",
                        "x-csrf-token": csrf, "User-Agent": UA},
               cookies={".ROBLOSECURITY": ck}, timeout=30)
    return r.headers.get("rbx-authentication-ticket"), f"ticket_{r.status_code}"


def launch(ck):
    tk, why = ticket(ck)
    if not tk:
        return None, why
    btid = random.randint(10**14, 10**15)
    launcher = ("https://assetgame.roblox.com/game/PlaceLauncher.ashx?request=RequestGame"
                f"&placeId={PLACE}&isPlayTogetherGame=false&browserTrackerId={btid}")
    url = ("roblox-player:1+launchmode:play+gameinfo:" + tk +
           "+launchtime:" + str(int(time.time() * 1000)) +
           "+placelauncherurl:" + urllib.parse.quote(launcher, safe="") +
           "+browsertrackerid:" + str(btid) +
           "+robloxLocale:en_us+gameLocale:en_us+channel:+LaunchExp:InApp")
    return subprocess.Popen([str(exe_path()), url]), "launched"


def kill_client():
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force"],
                   capture_output=True)


def newest_log():
    f = [x for x in LOGS.glob("*_Player_*.log") if "Installer" not in x.name]
    f.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return f[0] if f else None


def verdict_since(path, t0):
    try:
        txt = path.read_text(encoding="utf-8", errors="replace")
    except Exception:
        return None, ""
    lines = [l for l in txt.splitlines() if l[:24] >= t0[:24]] if t0 else txt.splitlines()
    body = "\n".join(lines)
    if "game_join_loadtime" in body:
        return "joined", body
    if "challengeInvalidated" in body:
        return "rejected", body
    return None, body


def main():
    accs = [l.strip() for l in (HERE / "accounts.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    if installer_busy():
        print("installer busy — waiting up to 3 min")
        for _ in range(18):
            time.sleep(10)
            if not installer_busy():
                break
    summary = {}
    for line in accs:
        user, pwd, ck = line.split(":", 2)
        res = "no-ticket"
        for attempt in range(1, MAX_REJOINS + 1):
            kill_client(); time.sleep(2)
            cleared = clear_px()
            p, why = launch(ck)
            if not p:
                print(f"{user[:14]:15s} rejoin {attempt}: launch failed ({why})", flush=True)
                res = why
                break
            t0 = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime())
            time.sleep(11)
            h = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                                "-File", str(HERE / "uia_hold_human.ps1")],
                               capture_output=True, text=True)
            held = "disappeared=True" in (h.stdout or "")
            verdict = None
            log = newest_log()
            for _ in range(12):                      # up to ~24s for a verdict
                time.sleep(2)
                log = newest_log()
                if log:
                    verdict, _body = verdict_since(log, t0)
                if verdict:
                    break
            print(f"{user[:14]:15s} rejoin {attempt}: px_cleared={cleared} held={held} verdict={verdict}", flush=True)
            if verdict == "joined":
                res = f"joined@{attempt}"
                break
            res = "exhausted"
            kill_client(); time.sleep(2)
        summary[user] = res
        print(f"{user[:14]:15s} => {res}", flush=True)
        if res.startswith("joined"):
            kill_client(); time.sleep(2)
    print("\nSUMMARY")
    for u, r in summary.items():
        print(f"  {u[:18]:19s} {r}")


if __name__ == "__main__":
    main()
