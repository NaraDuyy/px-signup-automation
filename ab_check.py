"""A/B readout: does the faithful input path run, and what happens after it."""
import collections
import glob
import os
import re
import time

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-24:]
cut = time.time() - 900
keys = collections.Counter()
codes = collections.Counter()
reached = collections.Counter()
for f in files:
    if os.path.getmtime(f) < cut:
        continue
    txt = open(f, errors="ignore").read()
    if not txt:
        continue
    reached["logs"] += 1
    if re.search(r"after keys value='[^']+'", txt):
        reached["keys_landed"] += 1
    if "after keys value=''" in txt:
        reached["keys_empty"] += 1
    if "after insertText" in txt:
        reached["typed_with_insertText"] += 1
    if "set by keys" in txt:
        reached["selects_by_keys"] += 1
    if "set via select" in txt:
        reached["selects_by_js"] += 1
    if "scroll + dwell" in txt:
        reached["dwell"] += 1
    if "Sign Up -> OS click: True" in txt:
        reached["submitted"] += 1
    if "ACCOUNT CREATED" in txt:
        reached["created"] += 1
    for m in re.finditer(r"\[sig\] signup answered (\d+)", txt):
        codes[m.group(1)] += 1
    if "refused_403" in txt:
        reached["refused_403"] += 1
    if "MISMATCH" in txt:
        keys["mismatch"] += 1
    if "faithful] key typing failed" in txt:
        keys["type_failed"] += 1
    if "faithful] select keys failed" in txt:
        keys["select_failed"] += 1
    if "keys left" in txt:
        keys["select_off_target"] += 1
print("window: last 15 min,", reached["logs"], "logs")
for k in ("keys_landed", "keys_empty", "typed_with_insertText", "selects_by_keys",
          "selects_by_js", "dwell", "submitted", "created", "refused_403"):
    print(f"  {k:<22} {reached[k]}")
print("http codes:", dict(codes))
print("faults:", dict(keys))
