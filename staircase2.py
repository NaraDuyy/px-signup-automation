"""Second staircase: 56 and 60 slots on hoang9, measured from hoang9's OWN
counter so the second host's output cannot contaminate the comparison.

3 min warm-up (not counted), 20 min measured, plus created wall-time and CPU.
Leaves the box on 52 (best measured so far).
"""
import re
import subprocess
import time

KEY = r"C:\Users\ADMIN\.ssh\dedicated_ed25519"
BOX = "ADMIN@100.78.45.10"
REPO = r"C:\Users\ADMIN\Desktop\roblox-account-checker"
SSH = [r"C:\Windows\System32\OpenSSH\ssh.exe", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=NUL", "-o", "ConnectTimeout=20", "-i", KEY]


def sh(cmd, host=BOX, timeout=120):
    try:
        return subprocess.run(SSH + [host, cmd], capture_output=True, text=True,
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


def box_created():
    """The box's own cumulative created counter from its runner."""
    out = sh('powershell -NoProfile -Command "(Select-String -Path C:\\px-signup\\cdp_live.log '
             '-Pattern \'created=\' | Select-Object -Last 1).Line"')
    m = re.search(r"created=(\d+)", out)
    return int(m.group(1)) if m else 0


out_path = REPO + r"\staircase.txt"
with open(out_path, "a", encoding="utf-8") as fh:
    fh.write(f"\n=== high-end staircase (hoang9 only) {time.strftime('%H:%M:%S')} ===\n")

for n in (56, 60):
    set_windows(n)
    restart()
    time.sleep(180)
    c0, t0 = box_created(), time.time()
    time.sleep(1200)
    c1, t1 = box_created(), time.time()
    mins = max(1, round((t1 - t0) / 60))
    rate = (c1 - c0) * 60 // mins
    lat = sh('cd C:\\px-signup & "C:\\Program Files\\Python313\\python.exe" latency.py', timeout=200)
    created = [l.strip() for l in lat.splitlines() if l.startswith("created")]
    stats = sh('powershell -NoProfile -Command "Get-Content C:\\px-signup\\stats.csv -Tail 3"')
    cpu = [l.split(",")[1] for l in stats.splitlines() if l.startswith("20")]
    line = f"windows={n} start={time.strftime('%H:%M:%S', time.localtime(t0))} " \
           f"box_delta={c1-c0} min={mins} rate={rate}/h  " \
           f"{created[0] if created else 'latency n/a'}  cpu={'/'.join(cpu)}"
    with open(out_path, "a", encoding="utf-8") as fh:
        fh.write(line + "\n")
    print(line, flush=True)

set_windows(52)
restart()
with open(out_path, "a", encoding="utf-8") as fh:
    fh.write("hoang9 restored to windows=52\n")
print("high-end staircase done", flush=True)
