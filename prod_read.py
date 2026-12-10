import glob
import json
import os
import re
import time

# 1) accounts: what the host says it created
lines = [l.strip() for l in open("created.txt", errors="ignore") if l.strip()]
print("created_total_lines", len(lines))
for l in lines[-6:]:
    print("  last:", l[:160])

# 2) created rows in cdp_live.jsonl, by hour, today
rows = []
for l in open("cdp_live.jsonl", errors="ignore"):
    try:
        d = json.loads(l)
    except Exception:
        continue
    if d.get("ok") or d.get("kind") == "created":
        rows.append(d)
print("jsonl_created_rows", len(rows))
for d in rows[-5:]:
    print("  ", d.get("ts"), d.get("kind"), d.get("user"), d.get("ip"), d.get("dur_s"))

# 3) the literally last responses the site gave
sig = []
for f in sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-25:]:
    for m in re.finditer(r"\[sig\] signup answered [^\n]*", open(f, errors="ignore").read()):
        sig.append((os.path.getmtime(f), f, m.group(0)))
sig.sort()
print("sig_samples", len(sig))
for _, f, line in sig[-3:]:
    print("  ", f, line[:700])
