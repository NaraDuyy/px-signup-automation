"""Show how attempts end: last lines of the three longest recent driver logs."""
import glob
import os

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-10:]
files = [f for f in files if os.path.getsize(f) > 900][-3:]
for f in files:
    lines = open(f, errors="ignore").read().splitlines()
    print(f"== {os.path.basename(f)} ({len(lines)} lines)")
    for ln in lines[-10:]:
        print("   ", ln[:150])
