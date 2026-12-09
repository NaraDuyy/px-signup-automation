import glob
import os
import re

fs = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-30:]
out = []
for f in fs:
    for m in re.finditer(r"\[dom:[^\n]*", open(f, errors="ignore").read()):
        out.append((f, m.group(0)))
print("dom_samples", len(out))
for f, line in out[-3:]:
    print(" ", f, line[:800])
