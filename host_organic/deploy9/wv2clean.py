"""wv2clean.py - hard reset of the hoang9 fleet after the 06:10 relay/chrome pile-up.

  1) stop wv9multi, kill run_multi, kill the 40 worker pythons + all relays
  2) taskkill every chrome.exe (leaked instances from failed attempts)
  3) wipe leftover C:\\wv2\\prof dirs
  4) gen_pool.py --refresh --n 100000 (seed+1)
  5) schtasks /run wv9multi
"""
import os
import shutil
import subprocess
import sys
import time

PY = sys.executable
PW = r"C:\wv2\pw"
PROF = r"C:\wv2\prof"


def run(args):
    r = subprocess.run(args, capture_output=True, text=True)
    o = ((r.stdout or "") + (r.stderr or "")).strip()
    print("$", " ".join(args)[:110], "->", o[-160:].replace("\n", " | "))
    return r.returncode


def kill_pythons():
    import base64
    ps = (
        "Get-CimInstance Win32_Process -Filter \"Name='python.exe'\" | "
        "Where-Object { $_.CommandLine -match 'wv2_cdp_159|authproxy' } | "
        "ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue; $_.ProcessId }"
    )
    enc = base64.b64encode(ps.encode("utf-16-le")).decode()
    r = subprocess.run(["powershell", "-NoProfile", "-EncodedCommand", enc], capture_output=True, text=True)
    print("killed pythons:", (r.stdout or "").split())


def main():
    me = os.getpid()
    run(["schtasks", "/change", "/tn", "wv2ensure", "/disable"])
    run(["schtasks", "/end", "/tn", "wv9multi"])
    run([PY, PW + r"\w9ctl.py", "killrun"])
    run([PY, PW + r"\w9ctl.py", "stop"])
    time.sleep(2)
    kill_pythons()
    run(["taskkill", "/F", "/IM", "chrome.exe"])
    time.sleep(3)
    n = 0
    for d in os.listdir(PROF):
        p = os.path.join(PROF, d)
        if os.path.isdir(p):
            shutil.rmtree(p, ignore_errors=True)
            n += 1
    print("wiped prof dirs", n)
    run([PY, PW + r"\gen_pool.py", "--refresh", "--n", "100000"])
    run(["schtasks", "/run", "/tn", "wv9multi"])
    run(["schtasks", "/change", "/tn", "wv2ensure", "/enable"])
    print("clean restart issued")


if __name__ == "__main__":
    main()
