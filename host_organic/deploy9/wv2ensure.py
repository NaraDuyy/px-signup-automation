"""wv2ensure.py - keep the Hoang9 20-worker signup fleet alive without a human.

Scheduled task wv2ensure (principal wv2auto, logon trigger + every 3 minutes)
runs this script.
  - any worker python (wv2_cdp_159.py) alive -> exit.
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


def main():
    n = workers()
    if n < 0:
        log("worker probe failed -> skip")
        print("probe failed")
        return 0
    if n > 0:
        print("workers=%d alive" % n)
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
