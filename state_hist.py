"""Classify each live driver log by the last thing it did."""
import collections
import glob
import os
import re

files = glob.glob(r"C:\px-signup\live_*_drv.log")
c = collections.Counter()
samples = {}
for f in files:
    try:
        txt = open(f, encoding="utf-8", errors="replace").read()
    except Exception:
        continue
    low = txt.lower()
    if "account created" in low:
        k = "created"
    elif "px hold challenge" in low:
        k = "px_hold"
    elif "refusal screen detected" in low:
        k = "refusal_screen"
    elif "[sig] signup answered" in low:
        k = "refusal_sig"
    elif "could not acquire the input lock" in low:
        k = "input_lock"
    elif "host did not boot" in low:
        k = "host_gone"
    elif "password field stayed empty" in low or "not settled" in low:
        k = "identity_gate"
    elif re.search(r"catch-up\[\d+\]: idle", txt) and "catch-up[" in txt:
        n = len(re.findall(r"catch-up\[\d+\]", txt))
        k = "wizard_stall" if n >= 6 else "wizard_step"
    elif "username typed" in low:
        k = "typing"
    elif "build:" in low:
        k = "just_started"
    elif len(txt) < 60:
        k = "empty"
    else:
        k = "other"
    c[k] += 1
    samples.setdefault(k, (os.path.basename(f), txt.strip().splitlines()[-1][:100] if txt.strip() else ""))

print("driver logs:", len(files))
for k, v in c.most_common():
    name, last = samples[k]
    print(f"  {k:14s} {v:3d}   e.g. {name}: {last}")
