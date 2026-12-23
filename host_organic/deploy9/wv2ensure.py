"""wv2ensure.py - keep the Hoang9 20-worker signup fleet alive without a human.

Scheduled task wv2ensure (principal wv2auto, logon trigger + every 3 minutes)
runs this script.
  - any worker python (wv2_cdp_159.py) alive AND relays listening -> exit.
  - workers alive but their local auth relays (127.0.0.1:8913+) dead
    -> stuck state (seen 06:10 PST 2026-12-23): hard reset via wv2clean.py.
  - none alive (batch hit its 100-attempt cap, the 13:00 disk_clean python
    kill, a crash, a fresh boot ...) -> clean leftovers, rotate the session
    pool (gen_pool.py --refresh), start task wv9multi again.

That gives an endless loop: batch -> auto refresh -> new batch -> ...
"""
import os
import subprocess
import sys
import time

PY = r"C:\Program Files\Python313\python.exe"
PW = r"C:\wv2\pw"
LOG = r"C:\wv2\logs\wv2ensure.log"
STRIKE = r"C:\wv2\logs\wv2ensure_strike.txt"


def log(msg):
    try:
        with open(LOG, "a", encoding="utf-8") as f:
            f.write("%s %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), msg))
    except Exception:  # noqa: BLE001
        pass


def sh(args, timeout=300):
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
        return ((r.stdout or "") + (r.stderr or "")).strip()
    except Exception as e:  # noqa: BLE001
        return "ERR " + repr(e)


def workers():
    ps = ("@(Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'python.exe' "
          "-and $_.CommandLine -like '*wv2_cdp_159*' }).Count")
    out = sh(["powershell", "-NoProfile", "-Command", ps], 120)
    try:
        return int(out.strip().splitlines()[-1])
    except Exception:  # noqa: BLE001
        return -1


def strike_arm():
    """two consecutive suspect ticks (3 min apart) are needed before a reset"""
    now = time.time()
    try:
        with open(STRIKE) as f:
            ts = float((f.read() or "0").strip() or 0)
        if now - ts < 600:
            open(STRIKE, "w").write("")
            return True
    except Exception:  # noqa: BLE001
        pass
    try:
        open(STRIKE, "w").write(str(now))
    except Exception:  # noqa: BLE001
        pass
    return False


def relays():
    """count local auth relays listening on 127.0.0.1:89xx"""
    out = sh(["netstat", "-ano"], 120)
    n = 0
    for line in out.splitlines():
        if "LISTENING" in line and "127.0.0.1:89" in line:
            n += 1
    return n


def main():
    n = workers()
    if n < 0:
        log("worker probe failed -> skip")
        print("probe failed")
        return 0
    if n > 0:
        r = relays()
        if n < 10 or r * 4 >= n:
            try:
                open(STRIKE, "w").write("")
            except Exception:  # noqa: BLE001
                pass
            print("workers=%d relays=%d alive" % (n, r))
            return 0
        if not strike_arm():
            log("workers=%d relays=%d suspect (strike 1) -> recheck next tick" % (n, r))
            print("suspect")
            return 0
        log("workers=%d relays=%d stuck confirmed -> hard reset" % (n, r))
        out = sh([PY, os.path.join(PW, "wv2clean.py")], 900)
        log("clean: " + out[-200:].replace("\n", " | "))
        print(out)
        return 0
    log("no workers -> refresh pool + start")
    print(sh([PY, os.path.join(PW, "w9ctl.py"), "stop"]))        # leftover chrome
    print(sh([PY, os.path.join(PW, "w9ctl.py"), "killrun"], 120))
    out = sh([PY, os.path.join(PW, "gen_pool.py"), "--refresh", "--n", "100000"])
    log("pool: " + out[-160:])
    print(out)
    sh(["schtasks", "/end", "/tn", "wv9multi"], 60)
    out = sh(["schtasks", "/run", "/tn", "wv9multi"], 60)
    log("start: " + out[-160:])
    print(out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
