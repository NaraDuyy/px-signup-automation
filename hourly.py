"""Hourly attempts / created / reasons, last two days."""
import collections
import json
import time

per = collections.defaultdict(lambda: collections.Counter())
for ln in open(r"C:\px-signup\cdp_live.jsonl", encoding="utf-8", errors="replace"):
    ln = ln.strip()
    if not ln:
        continue
    try:
        r = json.loads(ln)
    except Exception:
        continue
    t = r.get("ts") or 0
    lt = time.localtime(t)
    key = f"{lt.tm_mon:02d}-{lt.tm_mday:02d} {lt.tm_hour:02d}"
    per[key]["att"] += 1
    if r.get("kind") == "created":
        per[key]["created"] += 1
    else:
        per[key][str(r.get("kind"))[:12]] += 1

today = time.strftime("%m-%d")
yday = time.strftime("%m-%d", time.localtime(time.time() - 86400))
for day in (yday, today):
    print("==", day)
    for k in sorted(per):
        if not k.startswith(day):
            continue
        c = per[k]
        att, cr = c["att"], c["created"]
        if att < 5:
            continue
        ref = c["refusal"] + c["refused_403"]
        print(f"  {k}  attempts={att:4d} created={cr:4d} ({100.0*cr/att:5.1f}%)"
              f" refusal={100.0*ref/att:4.0f}% px={100.0*c['px_hold']/att:4.0f}%"
              f" other={100.0*c['other']/att:4.0f}%")
