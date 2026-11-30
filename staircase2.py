"""Second staircase: 56 and 60 slots, after the 50/48/46 ladder finishes.

Same protocol as staircase.py: 3 min warm-up not counted, 20 min measured,
records/hour landed at home plus the created wall-time distribution.
Leaves the box on 52 (best measured so far) until the numbers are read.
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
    fh.write(f"\n=== high-end staircase {time.strftime('%H:%M:%S')} ===\n")

for n in (56, 60):
    set_windows(n)
    restart()
    time.sleep(180)
    h0, t0 = home_count(), time.time()
    time.sleep(1200)
    h1, t1 = home_count(), time.time()
    mins = max(1, round((t1 - t0) / 60))
    rate = (h1 - h0) * 60 // mins
    line = f"windows={n} start={time.strftime('%H:%M:%S', time.localtime(t0))} " \
           f"delta={h1-h0} min={mins} rate={rate}/h"
    lat = sh('cd C:\\px-signup & "C:\\Program Files\\Python313\\python.exe" latency.py', 200)
    created = [l.strip() for l in lat.splitlines() if l.startswith("created")]
    line += "  " + (created[0] if created else "latency n/a")
    stats = sh('powershell -NoProfile -Command "Get-Content C:\\px-signup\\stats.csv -Tail 3"')
    cpu = [l.split(",")[1] for l in stats.splitlines() if l.startswith("20")]
    line += "  cpu=" + "/".join(cpu)
    with open(out, "a", encoding="utf-8") as fh:
        fh.write(line + "\n")
    print(line, flush=True)

set_windows(52)
restart()
with open(out, "a", encoding="utf-8") as fh:
    fh.write("restored windows=52 (best measured)\n")
print("high-end staircase done", flush=True)
