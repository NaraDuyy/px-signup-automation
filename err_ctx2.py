"""Literal error text inside driver logs: what 'cdp_dead' and 'host_gone' are."""
import collections
import glob
import os
import re

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-50:]
c = collections.Counter()
samples = collections.defaultdict(list)

for f in files:
    txt = open(f, errors="ignore").read()
    for m in re.finditer(r"\[cdp\][^\n]*", txt):
        c["cdp_rpc"] += 1
        if len(samples["cdp_rpc"]) < 4:
            samples["cdp_rpc"].append(f + ": " + m.group(0)[:200])
    if "CDP DEAD" in txt:
        c["cdp_dead_marker"] += 1
    for m in re.finditer(r"[^\n]*ConnectionError[^\n]*", txt):
        c["conn_err"] += 1
        if len(samples["conn_err"]) < 3:
            samples["conn_err"].append(f + ": " + m.group(0)[:200])
    for m in re.finditer(r"[^\n]*host did not boot[^\n]*", txt):
        c["no_boot"] += 1
        if len(samples["no_boot"]) < 2:
            samples["no_boot"].append(f + ": " + m.group(0)[:200])
    for m in re.finditer(r"[^\n]*Max retries exceeded[^\n]*", txt):
        c["max_retries"] += 1
        if len(samples["max_retries"]) < 2:
            samples["max_retries"].append(f + ": " + m.group(0)[:200])
    for m in re.finditer(r"[^\n]*ERR_(PROXY|TUNNEL|CONNECTION)[A-Z_]*[^\n]*", txt):
        c["net_err"] += 1
        if len(samples["net_err"]) < 3:
            samples["net_err"].append(f + ": " + m.group(0)[:200])

print("logs", len(files), dict(c))
for k, v in samples.items():
    print("---", k)
    for s in v:
        print("   ", s)
