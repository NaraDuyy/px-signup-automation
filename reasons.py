"""Reason histogram over the most recent attempts in cdp_live.log."""
import collections
import re

import os

p = r"C:\px-signup\cdp_live.log"
lines = open(p, encoding="utf-8", errors="replace").read().splitlines()[-400:]
c = collections.Counter()
for ln in lines:
    m = re.search(r"w\d+:\s+([a-z_]+)\s", ln)
    if m:
        c[m.group(1)] += 1
tot = sum(c.values()) or 1
for k, v in c.most_common():
    print(f"  {k:12s} {v:4d}  {100*v/tot:5.1f}%")
for ln in lines:
    if "attempts=" in ln:
        print("  summary:", ln.strip()[:120])
