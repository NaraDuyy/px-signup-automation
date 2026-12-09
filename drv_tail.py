"""Tail the newest driver logs with the interesting lines only."""
import glob
import os
import re

KEYS = re.compile(r"navigation|form rendered|gender|Continue|created|refus|signup form|"
                  r"stall|submit|fields:after|identity:|build:|px", re.I)
files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-3:]
for f in files:
    hits = [ln.strip() for ln in open(f, errors="ignore") if KEYS.search(ln)]
    print(f"== {os.path.basename(f)} ({len(hits)} hits)")
    for ln in hits[-9:]:
        print("   ", ln[:150])
