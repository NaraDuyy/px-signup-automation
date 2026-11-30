"""Launch the game client from a ticket minted inside a logged-in browser
session (login_run.py -> tickets_*.jsonl), handle the join challenge with the
UIA press-and-hold, and report the join verdict.

Usage: python launch_from_ticket.py tickets_test192.jsonl [count]
"""
import json
import os
import pathlib
import random
import subprocess
import sys
import time
import urllib.parse

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
PLACE = "920587237"
LOGS = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "logs"
ROOTS = [pathlib.Path(r"C:/Program Files/Roblox/Versions"),
         pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"]


def exe_path():
    c = []
    for r in ROOTS:
        c += list(r.glob("version-*/RobloxPlayerBeta.exe"))
    c.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return c[0]


def kill_client():
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force"],
                   capture_output=True)


def newest_log():
    f = [x for x in LOGS.glob("*_Player_*.log") if "Installer" not in x.name]
    f.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return f[0] if f else None


def launch(ticket):
    btid = random.randint(10**14, 10**15)
    launcher = ("https://assetgame.roblox.com/game/PlaceLauncher.ashx?request=RequestGame"
                f"&placeId={PLACE}&isPlayTogetherGame=false&browserTrackerId={btid}")
    url = ("roblox-player:1+launchmode:play+gameinfo:" + ticket +
           "+launchtime:" + str(int(time.time() * 1000)) +
           "+placelauncherurl:" + urllib.parse.quote(launcher, safe="") +
           "+browsertrackerid:" + str(btid) +
           "+robloxLocale:en_us+gameLocale:en_us+channel:+LaunchExp:InApp")
    return subprocess.Popen([str(exe_path()), url])


def verdict(log, since):
    try:
        txt = log.read_text(encoding="utf-8", errors="replace")
    except Exception:
        return None
    body = "\n".join(l for l in txt.splitlines() if l[:19] >= since[:19])
    if "game_join_loadtime" in body:
        return "joined"
    if "challengeInvalidated" in body:
        return "captcha_rejected"
    if "challengedByGcs" in body:
        return "challenged"
    return None


def main():
    src = pathlib.Path(sys.argv[1])
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    rows = [json.loads(l) for l in src.read_text(encoding="utf-8").splitlines() if l.strip()][:count]
    for row in rows:
        user, tk = row["user"], row["ticket"]
        kill_client(); time.sleep(2)
        since = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime())
        launch(tk)
        time.sleep(12)
        h = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                            "-File", str(HERE / "uia_hold_human.ps1")],
                           capture_output=True, text=True, timeout=90)
        held = "disappeared=True" in (h.stdout or "")
        res = None
        for _ in range(20):
            time.sleep(2)
            log = newest_log()
            if log:
                res = verdict(log, since)
            if res == "joined":
                break
        print(f"{user[:16]:17s} held={held} -> {res or 'no_verdict'}", flush=True)
    kill_client()


if __name__ == "__main__":
    main()
