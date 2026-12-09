"""Timestamps, not just content: is anything moving at all?"""
import os
import pathlib
import subprocess
import time

HERE = pathlib.Path(r"C:\px-signup")
now = time.strftime("%H:%M:%S")
print("now:", now)
for pat in ("cdp_live.log", "live_*_drv.log", "live_*_host.log"):
    files = sorted(HERE.glob(pat), key=lambda p: p.stat().st_mtime, reverse=True)[:3]
    for f in files:
        st = f.stat()
        print(f"  {f.name:22s} {time.strftime('%H:%M:%S', time.localtime(st.st_mtime))} {st.st_size}B")

out = subprocess.run(["powershell", "-NoProfile", "-Command",
                      "Get-CimInstance Win32_Process -Filter \"Name='python.exe'\" | "
                      "Where-Object { $_.CommandLine -match 'run_cdp_live' } | "
                      "Select-Object ProcessId,CreationDate | Format-List"],
                     capture_output=True, text=True, timeout=40)
print(out.stdout.replace("\r", "").strip()[:400])
