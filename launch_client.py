"""Client-only join: inject the cookie, launch the client at a place, no browser.

The client reads .ROBLOSECURITY from its own store; with a valid cookie it does
not need the ticket handshake that 403s. Launch URI still needs a PlaceLauncher
URL so the client knows where to go.

    python launch_client.py <account_index> [place_id]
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

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable


def kill_clients():
    out = subprocess.run(["tasklist", "/FO", "CSV", "/NH"],
                         capture_output=True, text=True).stdout
    n = 0
    for line in out.splitlines():
        if line.lower().startswith("robloxplayerbeta"):
            pid = line.split(",")[1].strip('"')
            subprocess.run(["taskkill", "/F", "/PID", pid],
                           capture_output=True, text=True)
            n += 1
    time.sleep(2)
    return n


def main():
    idx = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    place = sys.argv[2] if len(sys.argv) > 2 else "920587237"

    print("killed clients:", kill_clients())
    r = subprocess.run([PY, "-u", "cookie_store5.py", "set", str(idx)],
                       cwd=str(HERE), capture_output=True, text=True)
    print(r.stdout.strip()[:200])

    # restore system proxy is OFF: client goes direct here on purpose, to see
    # whether the stored cookie alone is enough (no browser, no proxy juggling)
    btid = random.randint(10 ** 14, 10 ** 15)
    launcher = ("https://www.roblox.com/Game/PlaceLauncher.ashx?request=RequestGame"
                "&placeId=%s&isPlayTogetherGame=false&browserTrackerId=%d"
                "&referredByPlayerId=0&joinAttemptOrigin=PlayButton" % (place, btid))
    uri = ("roblox-player:1+launchmode:play+launchtime:%d+placelauncherurl:%s"
           "+browsertrackerid:%d+robloxLocale:en_us+gameLocale:en_us+LaunchExp:InApp"
           % (int(time.time() * 1000), urllib.parse.quote(launcher, safe=""), btid))

    cands = []
    for root in (pathlib.Path(r"C:/Program Files/Roblox/Versions"),
                 pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"):
        cands += list(root.glob("version-*/RobloxPlayerBeta.exe"))
    cands.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    print("client:", cands[0].name)

    logs = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "logs"
    before = {p.name for p in logs.glob("*.log")}
    proc = subprocess.Popen([str(cands[0]), uri], close_fds=True)
    print("launched pid:", proc.pid)

    newest, deadline = None, time.time() + 90
    while time.time() < deadline:
        time.sleep(3)
        fresh = [p for p in logs.glob("*.log") if p.name not in before]
        if fresh:
            newest = max(fresh, key=lambda p: p.stat().st_mtime)
            break
    print("new log:", newest.name if newest else "none")
    time.sleep(35)
    if newest:
        txt = newest.read_text(encoding="utf-8", errors="replace")
        keys = [l for l in txt.splitlines()
                if re.search(r"WebLogin|GameJoin|Joining|PlaceLauncher|statusCode:4|"
                             r"statusCode:5|Connected|disconnect|cookie|Cookie", l)]
        for l in keys[-12:]:
            print("  ", l[:175])
    print("client alive:", proc.poll() is None)


if __name__ == "__main__":
    main()
