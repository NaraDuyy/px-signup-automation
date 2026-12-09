"""Newest created rows from the runner's jsonl."""
import json
import time

p = r"C:\px-signup\cdp_live.jsonl"
ts = []
for ln in open(p, encoding="utf-8", errors="replace"):
    ln = ln.strip()
    if not ln:
        continue
    try:
        r = json.loads(ln)
    except Exception:
        continue
    if r.get("kind") == "created":
        ts.append(r.get("ts") or 0)
ts.sort()
if ts:
    print("last created:", time.strftime("%m-%d %H:%M:%S", time.localtime(ts[-1])))
    print("last 3:", ", ".join(time.strftime("%m-%d %H:%M:%S", time.localtime(t)) for t in ts[-3:]))
    minute = int(ts[-1] // 60)
    today = sum(1 for t in ts if int(t // 60) // 1440 == minute // 1440)
    print("today created:", today)
else:
    print("no created rows")
