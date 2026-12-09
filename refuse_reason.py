"""What the server actually answers on a refused signup, and when."""
import collections
import glob
import os
import re

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-40:]
codes = collections.Counter()
bodies = collections.Counter()
times = []
for f in files:
    for ln in open(f, errors="ignore"):
        m = re.search(r"\[sig\] signup answered (\d+) ->\s*(.*)", ln)
        if m:
            codes[m.group(1)] += 1
            bodies[m.group(2).strip()[:120]] += 1
        m = re.search(r"refused at \+(\d+)s", ln)
        if m:
            times.append(int(m.group(1)))
        m = re.search(r"refusal screen detected:\s*(.*)", ln)
        if m:
            bodies["SCREEN " + m.group(1).strip()[:110]] += 1
print("files:", len(files))
print("http codes:", dict(codes))
print("refused-at times:", collections.Counter(times).most_common(8))
print("bodies:")
for b, n in bodies.most_common(6):
    print(f"  {n:3d}x {b[:130]}")
