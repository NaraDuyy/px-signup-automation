"""wv2clean.py - hard reset of the hoang9 fleet (relay/chrome pile-up).

  1) stop wv9multi, kill run_multi, kill the worker pythons + relays
  2) taskkill every chrome.exe (leaked instances from failed attempts)
  3) wipe leftover C:\\wv2\\prof dirs
  4) gen_pool.py --refresh --n 100000 (seed+1)
  5) schtasks /run wv9multi

Every step has a timeout and logs to C:\\wv2\\logs\\wv2clean.log, so a slow step
can never hang the watchdog again (it used to run 15 min and get killed).
It no longer disables wv2ensure - the caller guards with wv2_clean.lock.
"""
import base64
import os
import shutil
import subprocess
import sys
import time

PY = sys.executable
PW = r"C:\wv2\pw"
PROF = r"C:\wv2\prof"
LOGF = r"C:\wv2\logs\wv2clean.log"


def log(msg):
    line = "%s %s" % (time.strftime("%Y-%m-%d %H:%M:%S"), msg)
    print(line, flush=True)
    try:
        with open(LOGF, "a", encoding="utf-8") as f:
            f.write(line + "\n")
    except Exception:  # noqa: BLE001
        pass


def run(args, timeout=60):
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
        o = ((r.stdout or "") + (r.stderr or "")).strip()
        log("$ " + " ".join(args)[:90] + " -> " + o[-140:].replace("\n", " | "))
        return r.returncode
    except Exception as e:  # noqa: BLE001
        log("$ " + " ".join(args)[:90] + " -> ERR " + repr(e)[:120])
        return -1


def pskill(procname, match, timeout=180):
    ps = ("Get-CimInstance Win32_Process -Filter \"Name='%s'\" | "
          "Where-Object { $_.CommandLine -match '%s' } | "
          "ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue; $_.ProcessId }"
          % (procname, match))
    enc = base64.b64encode(ps.encode("utf-16-le")).decode()
    return run(["powershell", "-NoProfile", "-EncodedCommand", enc], timeout)


def main():
    log("---- clean start ----")
    run(["schtasks", "/end", "/tn", "wv9multi"], 30)
    pskill("cmd.exe", "run_multi")
    pskill("python.exe", "wv2_cdp_159")
    pskill("python.exe", "authproxy")
    run(["taskkill", "/F", "/IM", "chrome.exe"], 300)
    time.sleep(3)
    n = 0
    try:
        for d in os.listdir(PROF):
            p = os.path.join(PROF, d)
            if os.path.isdir(p):
                shutil.rmtree(p, ignore_errors=True)
                n += 1
    except Exception as e:  # noqa: BLE001
        log("prof wipe err " + repr(e)[:120])
    log("wiped prof dirs %d" % n)
    run([PY, PW + r"\gen_pool.py", "--refresh", "--n", "100000"], 120)
    run(["schtasks", "/run", "/tn", "wv9multi"], 60)
    log("---- clean done ----")


if __name__ == "__main__":
    main()
