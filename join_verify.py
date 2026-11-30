"""Join gate: launch the local client once per account, handle Captcha V2 with a
UIA press-and-hold, and record PASS only when the client actually joins.

No relaunch: each launch redeems the ticket, which rotates .ROBLOSECURITY and
invalidates the cookie copy we hold, so retries burn accounts.

Usage:
    python join_verify.py accounts.txt          # user:pass:cookie per line
Outputs:
    join_pass.txt   lines that joined   (allowed into ZeroFarm)
    join_fail.txt   user<TAB>reason
"""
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
PASS = HERE / "join_pass.txt"
FAIL = HERE / "join_fail.txt"


def exe_path():
    c = []
    for r in ROOTS:
        c += list(r.glob("version-*/RobloxPlayerBeta.exe"))
    c.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return c[0]


WVC = (pathlib.Path(os.environ["LOCALAPPDATA"])
       / "Roblox/UniversalApp/WebView2/EBWebView/Default/Network/Cookies")


def alive(ck):
    """One cheap call: a 401 cookie can never mint a ticket, so skip it."""
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         headers={"Cookie": ".ROBLOSECURITY=" + ck, "User-Agent": UA},
                         timeout=15, proxies={"http": None, "https": None})
        return r.status_code == 200
    except Exception:
        return False


def clear_px():
    """Stale _px3/_pxvid/pxcts stop the challenge widget from rendering a button."""
    try:
        import sqlite3
        con = sqlite3.connect(str(WVC), timeout=10)
        n = con.execute("DELETE FROM cookies WHERE host_key='.roblox.com' "
                        "AND name IN ('_px3','_pxvid','pxcts')").rowcount
        con.commit(); con.close()
        return n
    except Exception as e:
        return f"err_{type(e).__name__}"


def newest_player_log():
    f = [x for x in LOGS.glob("*_Player_*.log") if "Installer" not in x.name]
    f.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return f[0] if f else None


def installer_busy():
    r = subprocess.run(["powershell", "-NoProfile", "-Command",
                        "@(Get-Process RobloxPlayerInstaller -ErrorAction SilentlyContinue).Count"],
                       capture_output=True, text=True)
    try:
        return int((r.stdout or "0").strip().splitlines()[-1]) > 0
    except Exception:
        return False


def kill_client():
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force"],
                   capture_output=True)


def ticket(ck):
    s = requests.Session(); s.trust_env = False
    try:
        return _ticket(s, ck)
    except requests.RequestException as e:
        return None, f"net_error_{type(e).__name__}"


def _ticket(s, ck):
    r0 = s.post("https://auth.roblox.com/v2/logout", cookies={".ROBLOSECURITY": ck}, timeout=30)
    csrf = r0.headers.get("x-csrf-token")
    if not csrf:
        return None, f"cookie_{r0.status_code}"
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


def verdict(log, since_iso):
    try:
        txt = log.read_text(encoding="utf-8", errors="replace")
    except Exception:
        return None
    body = "\n".join(l for l in txt.splitlines() if l[:19] >= since_iso[:19])
    if "game_join_loadtime" in body:
        return "joined"
    if "challengeInvalidated" in body:
        return "captcha_rejected"
    return None


def main():
    src = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "accounts.txt")
    accs = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()]
    print(f"accounts: {len(accs)} | installer busy: {installer_busy()}")
    if installer_busy():
        for _ in range(18):
            time.sleep(10)
            if not installer_busy():
                break
    passed, failed = [], []
    for line in accs:
        user, pwd, ck = line.split(":", 2)
        if not alive(ck):
            print(f"{user[:16]:17s} dead cookie -> skipped", flush=True)
            failed.append((user, "dead_cookie"))
            continue
        kill_client(); time.sleep(2)
        clear_px()
        p, why = launch(ck)
        if not p:
            print(f"{user[:16]:17s} {why}", flush=True)
            failed.append((user, why))
            continue
        since = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime())
        time.sleep(12)
        h = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                            "-File", str(HERE / "uia_hold_human.ps1")],
                           capture_output=True, text=True)
        held = "disappeared=True" in (h.stdout or "") + (h.stderr or "")
        res = None
        for _ in range(15):                     # up to ~30 s for the verdict
            time.sleep(2)
            log = newest_player_log()
            if log:
                res = verdict(log, since)
            if res:
                break
        if res is None:
            res = "no_verdict"
        print(f"{user[:16]:17s} held={held} -> {res}", flush=True)
        if res == "joined":
            passed.append(line)
        else:
            failed.append((user, res))
        kill_client(); time.sleep(2)

    if passed:
        with open(PASS, "a", encoding="utf-8") as f:
            f.write("\n".join(passed) + "\n")
    if failed:
        with open(FAIL, "a", encoding="utf-8") as f:
            for u, r in failed:
                f.write(f"{u}\t{r}\n")
    print(f"\nPASS {len(passed)} / FAIL {len(failed)}")
    for u, r in failed:
        print(f"  fail {u[:18]:19s} {r}")


if __name__ == "__main__":
    main()
