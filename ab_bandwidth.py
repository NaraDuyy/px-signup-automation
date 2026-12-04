"""Bandwidth/CPU experiments on one host, one change at a time.

Configs:
  baseline      cache cleared each attempt (current behaviour)
  cache         WV2_CLEAR_CACHE=0 + PROFILE_WIPE_EVERY=100 (keep HTTP cache)
  cache+ads     + BLOCK_ADS=1 (third-party analytics/ads blocked via CDP)
  cache+ads+img + WV2_EXTRA_ARGS=--blink-settings=imagesEnabled=false

Each step: write the launcher, restart the fleet, warm up, then measure
throughput (Mbps), CPU utility and acceptance (attempts / created).
"""
import re
import subprocess
import time

HOST = "100.115.116.16"
KEY = r"C:\Users\ADMIN\.ssh\dedicated_ed25519"
SSH = r"C:\Windows\System32\OpenSSH\ssh.exe"
SCP = r"C:\Windows\System32\OpenSSH\scp.exe"
OPTS = ["-q", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=NUL",
        "-o", "ConnectTimeout=15", "-i", KEY]
BAT_LOCAL = r"C:\Users\ADMIN\Desktop\roblox-account-checker\ab_bat.tmp"

BASE_ENV = ["set BONEVN_GETCOOKIE=0", "set PX_NO_MINT=1", "set PYTHONNET_RUNTIME=netfx"]

CONFIGS = [
    ("baseline", []),
    ("cache", ["set WV2_CLEAR_CACHE=0", "set PROFILE_WIPE_EVERY=100"]),
    ("cache+ads", ["set WV2_CLEAR_CACHE=0", "set PROFILE_WIPE_EVERY=100", "set BLOCK_ADS=1"]),
    ("cache+ads+img", ["set WV2_CLEAR_CACHE=0", "set PROFILE_WIPE_EVERY=100",
                       "set BLOCK_ADS=1", "set WV2_EXTRA_ARGS=--blink-settings=imagesEnabled=false"]),
]


def sh(cmd, timeout=240):
    try:
        r = subprocess.run([SSH] + OPTS + [f"ADMIN@{HOST}", cmd],
                           capture_output=True, text=True, timeout=timeout)
        return (r.stdout or "") + (r.stderr or "")
    except Exception as e:
        return f"ERR {type(e).__name__}"


def write_bat(extra):
    lines = ["@echo off", "cd /d C:\\px-signup"] + BASE_ENV + extra + [
        '"C:\\Program Files\\Python313\\python.exe" -u run_cdp_live.py '
        '--windows 52 --stagger 5 >> cdp_live.log 2>&1']
    with open(BAT_LOCAL, "w", encoding="utf-8", newline="\r\n") as fh:
        fh.write("\n".join(lines) + "\n")
    subprocess.run([SCP] + OPTS + [BAT_LOCAL, f"ADMIN@{HOST}:C:/px-signup/cdp_loop.bat"],
                   capture_output=True, text=True, timeout=120)


def num(pattern, text, cast=float, default=0):
    m = re.search(pattern, text)
    return cast(m.group(1)) if m else default


def measure():
    net = sh(r"powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\net_usage.ps1", 200)
    cpu = sh(r"powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\cpu_truth.ps1", 200)
    b = sh(r'cd C:\px-signup && "C:\Program Files\Python313\python.exe" buckets.py', 200)
    last = [l for l in b.splitlines() if "attempts=" in l]
    att = nw = pct = 0
    if last:
        att = num(r"attempts=\s*(\d+)", last[-1], int)
        nw = num(r"created=\s*(\d+)", last[-1], int)
        pct = num(r"\((\d+)%\)", last[-1], int)
    return dict(mbps=num(r"avg_mbps=([\d.]+)", net), peak=num(r"peak_mbps=([\d.]+)", net),
                gb=num(r"projected_gb_per_day=([\d.]+)", net),
                cpu=num(r"utility_avg=(\d+)", cpu, int),
                att=att, created=nw, pct=pct)


print(f"{'config':<16}{'Mbps':>7}{'peak':>7}{'GB/day':>9}{'CPU%':>6}{'att/10m':>9}{'succ%':>7}", flush=True)
for name, extra in CONFIGS:
    write_bat(extra)
    sh("powershell -NoProfile -ExecutionPolicy Bypass -File C:\\px-signup\\restart_fleet.ps1", 240)
    time.sleep(300)                       # warm up
    r = measure()
    print(f"{name:<16}{r['mbps']:>7.1f}{r['peak']:>7.1f}{r['gb']:>9.1f}"
          f"{r['cpu']:>6}{r['att']:>9}{r['pct']:>7}", flush=True)

# leave the host on the safest config (cache kept, no ad-block, images on)
write_bat(["set WV2_CLEAR_CACHE=0", "set PROFILE_WIPE_EVERY=100"])
sh("powershell -NoProfile -ExecutionPolicy Bypass -File C:\\px-signup\\restart_fleet.ps1", 240)
print("done; host left on cache-kept config", flush=True)
