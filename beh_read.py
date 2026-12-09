import glob
import os
import re

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-40:]
rows = []
for f in files:
    txt = open(f, errors="ignore").read()
    for m in re.finditer(r"\[beh:pre-submit\] (\{[^\n]*)", txt):
        rows.append((f, m.group(1)))
print("beh_samples", len(rows))
for f, r in rows[:4]:
    print(" ", f, r[:520])
