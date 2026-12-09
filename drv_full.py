"""Print the full tail of the newest two driver logs."""
import glob
import os

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-2:]
for f in files:
    lines = open(f, errors="ignore").read().splitlines()
    print(f"== {os.path.basename(f)} ({len(lines)} lines, {os.path.getsize(f)}b)")
    for ln in lines[-16:]:
        print("   ", ln[:160])
