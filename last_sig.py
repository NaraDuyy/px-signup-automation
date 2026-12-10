import glob
import os
import re

L = []
for f in sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-70:]:
    for m in re.finditer(r"\[sig\] signup answered[^\n]*", open(f, errors="ignore").read()):
        L.append((os.path.getmtime(f), f, m.group(0)))
L.sort()
print("sig_lines", len(L))
if L:
    print("FILE", L[-1][1])
    print(L[-1][2][:700])
    print("FILE", L[-2][1])
    print(L[-2][2][:700])
