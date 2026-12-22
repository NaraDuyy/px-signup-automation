"""w9ctl.py - inspect / stop the hoang9 wv2 workers.

  python w9ctl.py status   -> last "-> outcome" line per worker log + proc counts
  python w9ctl.py stop     -> kill our python workers (wv2_cdp_159) and our chromes
  python w9ctl.py out      -> last 25 outcome lines across all worker logs

Only touches processes whose command line mentions wv2_cdp_159 / --remote-debugging-port,
so other production python/chrome on the host is left alone.
"""
import glob
import os
import subprocess
import sys

LOG = r"C:\wv2\logs"


def status():
    fs = sorted(glob.glob(os.path.join(LOG, "wv2_w*.log")))
    for f in fs:
        lines = [l.strip() for l in open(f, errors="replace") if " -> " in l]
        last = lines[-1][-88:] if lines else "(no outcome yet)"
        print(os.path.basename(f), "|", last)
    js = sorted(glob.glob(os.path.join(LOG, "wv2_multi_w*.jsonl")))
    n_home = n_cap = 0
    for f in js:
        for l in open(f, errors="replace"):
            if '"outcome": "home"' in l:
                n_home += 1
            elif '"outcome": "captcha"' in l:
                n_cap += 1
    print("jsonl home=%d captcha=%d" % (n_home, n_cap))
    ps = ("$p=Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*wv2_cdp_159*' }; "
          "$c=Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'chrome.exe' -and $_.CommandLine -like '*wv2\prof*' }; "
          "'workers=' + @($p).Count + ' chromes=' + @($c).Count")
    print(subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True).stdout.strip())


def out(n=25):
    import re
    rows = []
    for f in sorted(glob.glob(os.path.join(LOG, "wv2_w*.log"))):
        for l in open(f, errors="replace"):
            if re.search(r"\] -> [a-z_0-9]+ \(", l):
                rows.append(l.strip())
    for r in rows[-n:]:
        print(r[-120:])


def stats():
    import collections
    import json
    c = collections.Counter()
    homes = []
    for f in sorted(glob.glob(os.path.join(LOG, "wv2_multi_w*.jsonl"))):
        for l in open(f, errors="replace"):
            try:
                j = json.loads(l)
            except Exception:
                continue
            c[j.get("outcome")] += 1
            if j.get("outcome") == "home":
                homes.append((j.get("username"), j.get("tag")))
    print(dict(c))
    print("homes:", homes[-12:])


def stop():
    ps = ("$all = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'chrome.exe' }; "
          "$ours = $all | Where-Object { $_.CommandLine -like '*wv2*' }; "
          "$all | Where-Object { $_.CommandLine -like '*wv2*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; "
          "'chrome all=' + @($all).Count + ' ours=' + @($ours).Count + ' left=' + @(Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'chrome.exe' }).Count; "
          "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*wv2_cdp_159*' -and $_.Name -like 'python*' } | "
          "ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }")
    print(subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True).stdout.strip())


def layouts():
    for f in sorted(glob.glob(os.path.join(LOG, "wv2_w*.log"))):
        lays = [l.strip()[-70:] for l in open(f, errors="replace") if "layout=" in l]
        print(os.path.basename(f), "|", lays[0] if lays else "-")


def screen():
    import ctypes
    u = ctypes.windll.user32
    print("screen %dx%d" % (u.GetSystemMetrics(0), u.GetSystemMetrics(1)))


def cmdline():
    ps = ("Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'chrome.exe' } | "
          "Select-Object -First 3 | ForEach-Object { $_.CommandLine.Substring(0, [Math]::Min(220, $_.CommandLine.Length)) }")
    print(subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True).stdout[:1500])


def killrun():
    ps = ("$p = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'cmd.exe' -and $_.CommandLine -like '*run_multi.bat*' }; "
          "$p | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; 'killed=' + @($p).Count")
    print(subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True).stdout.strip())


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "status"
    {"status": status, "stop": stop, "out": lambda: out(25), "stats": stats, "layouts": layouts, "screen": screen, "cmdline": cmdline, "killrun": killrun}[cmd]()
