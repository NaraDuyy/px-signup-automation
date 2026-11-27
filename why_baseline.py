"""Why does the 16:00 baseline still out-produce the current config?

Compares two absolute windows from cdp_live.jsonl: attempt rate, success,
median duration per outcome, and how much wall-clock each outcome consumes.
"""
import collections
import json
import time
from datetime import datetime

rows = []
with open("cdp_live.jsonl", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if line:
            try:
                rows.append(json.loads(line))
            except Exception:
                pass


def window(start_hhmm, end_hhmm, label):
    today = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0)
    t0 = today.replace(hour=int(start_hhmm[:2]), minute=int(start_hhmm[3:]))
    t1 = today.replace(hour=int(end_hhmm[:2]), minute=int(end_hhmm[3:]))
    if t1 < t0:
        t1 = t1.replace(day=t1.day + 1)
    a = [r for r in rows if t0.timestamp() <= r["ts"] < t1.timestamp()]
    if not a:
        print(f"{label}: no rows")
        return
    hours = (t1 - t0).total_seconds() / 3600
    by = collections.defaultdict(list)
    for r in a:
        by[r.get("kind")].append(float(r.get("dur_s") or 0))
    created = len(by.get("created", []))
    total_attempt_time = sum(sum(v) for v in by.values())
    print(f"--- {label} ({start_hhmm}-{end_hhmm}) ---")
    print(f"attempts/h={len(a)/hours:.0f}  created/h={created/hours:.0f}  "
          f"success={created/len(a)*100:.1f}%")
    print(f"wall-clock in attempts: {total_attempt_time/60:.1f} min of "
          f"{hours*60:.0f} min ({total_attempt_time/(hours*3600)*100:.0f}% busy)")
    for k, v in sorted(by.items(), key=lambda kv: -len(kv[1])):
        v = sorted(v)
        med = v[len(v) // 2]
        print(f"  {k:10s} n={len(v):3d} median={med:5.0f}s total={sum(v):6.0f}s "
              f"({sum(v)/hours/60:4.0f} min/h)")


window("16:00", "17:00", "BASELINE")
window("19:40", "20:10", "CURRENT")
