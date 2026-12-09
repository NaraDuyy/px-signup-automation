import glob
import os
import re

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-20:]
hits = []
for f in files:
    txt = open(f, errors="ignore").read()
    for m in re.finditer(r"\[sig\] signup answered (\d+)[^\n]*", txt):
        hits.append(m.group(0))
print("files", len(files), "sig_lines", len(hits))
for line in hits[-4:]:
    print("  ", line[:420])
