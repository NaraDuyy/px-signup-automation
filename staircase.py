"""Slot staircase: hold each window count long enough to be valid, measure the
records/hour landed at home, and record the successful-attempt wall-time.

Runs 50 -> 48 -> 46 in sequence, 3 min warm-up + 20 min measurement each.
"""
import subprocess
import time

KEY = r"C:\Users\ADMIN\.ssh\dedicated_ed25519"
HOST = "ADMIN@100.78.45.10"
REPO = r"C:\Users\ADMIN\Desktop\roblox-account-checker"
SSH = [r"C:\Windows\System32\OpenSSH\ssh.exe", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=NUL", "-o", "ConnectTimeout=20", "-i", KEY, HOST]


def sh(cmd, timeout=120):
    try:
        return subprocess.run(SSH + [cmd], capture_output=True, text=True,
                              timeout=timeout).stdout
    except Exception:
        return ""


def set_windows(n):
    sh(f'powershell -NoProfile -Command "(Get-Content C:\\px-signup\\cdp_loop.bat -Raw) '
       f'-replace \'--windows \\d+\', \'--windows {n}\' | Set-Content C:\\px-signup\\cdp_loop.bat"')


def restart():
    sh("schtasks /end /tn WinCacheSvc")
    time.sleep(3)
    sh('powershell -NoProfile -Command "Get-Process python,msedgewebview2 -EA SilentlyContinue '
       '| Stop-Process -Force -EA SilentlyContinue; Start-Sleep 3"')
    sh("schtasks /run /tn WinCacheSvc")


def home_count():
    with open(REPO + r"\created.txt", encoding="utf-8", errors="replace") as f:
        return sum(1 for _ in f)


out = REPO + r"\staircase.txt"
with open(out, "a", encoding="utf-8") as fh:
    fh.write(f"\n=== staircase start {time.strftime('%H:%M:%S')} ===\n")

for n in (50, 48, 46):
    set_windows(n)
    restart()
    time.sleep(180)                      # warm-up, not counted
    h0, t0 = home_count(), time.time()
    time.sleep(1200)                     # 20-minute measurement
    h1, t1 = home_count(), time.time()
    mins = max(1, round((t1 - t0) / 60))
    rate = (h1 - h0) * 60 // mins
    line = f"windows={n} start={time.strftime('%H:%M:%S', time.localtime(t0))} " \
           f"delta={h1-h0} min={mins} rate={rate}/h"
    lat = sh('cd C:\\px-signup & "C:\\Program Files\\Python313\\python.exe" latency.py', 200)
    created = [l.strip() for l in lat.splitlines() if l.startswith("created")]
    line += "  " + (created[0] if created else "latency n/a")
    with open(out, "a", encoding="utf-8") as fh:
        fh.write(line + "\n")
    print(line, flush=True)

# leave the box at the best-known setting until the numbers are read
set_windows(44)
restart()
with open(out, "a", encoding="utf-8") as fh:
    fh.write("restored windows=44\n")
print("staircase done", flush=True)
