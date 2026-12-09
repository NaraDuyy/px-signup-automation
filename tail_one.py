import glob
import os

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-3:]
for f in files:
    print("=====", f, os.path.getsize(f), "bytes")
    lines = [ln.rstrip() for ln in open(f, errors="ignore") if ln.strip()]
    for ln in lines[-14:]:
        print("  ", ln[:150])
