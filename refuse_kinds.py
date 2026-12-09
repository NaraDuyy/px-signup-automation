"""Where does a 'refusal' actually come from: the network status, or the DOM?

Counts per surface so 'refusal' is not one undifferentiated bucket:
  sig        - the page's own signup request answered >=400
  screen:... - the DOM said so (page text or a visible challenge iframe)
  swallowed  - the submit produced no request at all
  hang       - request in flight, button spinning
"""
import collections
import glob
import os
import re
import time

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-60:]
c = collections.Counter()
samples = collections.defaultdict(list)
cut = time.time() - 1800

for f in files:
    if os.path.getmtime(f) < cut:
        continue
    txt = open(f, errors="ignore").read()
    c["logs"] += 1
    if re.search(r"Sign Up -> OS click: True", txt):
        c["submitted"] += 1
    if "ACCOUNT CREATED" in txt:
        c["created"] += 1
    for m in re.finditer(r"\[sig\] signup answered (\d+)[^\n]*", txt):
        c["sig_" + m.group(1)] += 1
        if len(samples["sig"]) < 3:
            samples["sig"].append(m.group(0)[:400])
    for m in re.finditer(r"refusal screen detected: ([a-z_0-9]+)", txt):
        c["screen_" + m.group(1)] += 1
        if len(samples["screen_" + m.group(1)]) < 2:
            i = txt.rfind("refusal screen detected:")
            samples["screen_" + m.group(1)].append(txt[i:i + 200].replace("\n", " "))
    if "px hold challenge up" in txt:
        c["px_hold"] += 1
    if "submit swallowed" in txt:
        c["swallowed"] += 1
    if "no answer +" in txt:
        c["hang"] += 1

print("logs(last 30 min):", c["logs"])
for k in sorted(c):
    if k != "logs":
        print(f"  {k:<22} {c[k]}")
for k, v in samples.items():
    for s in v:
        print(f"  sample[{k}]: {s[:300]}")
