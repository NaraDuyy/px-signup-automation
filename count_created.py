"""Count created accounts per day from the runner's jsonl."""
import collections
import json
import time

p = r"C:\px-signup\cdp_live.jsonl"
per_day = collections.Counter()
kinds = collections.Counter()
for ln in open(p, encoding="utf-8", errors="replace"):
    ln = ln.strip()
    if not ln:
        continue
    try:
        r = json.loads(ln)
    except Exception:
        continue
    k = r.get("kind")
    kinds[k] += 1
    if k == "created":
        ts = r.get("ts") or 0
        per_day[time.strftime("%m-%d", time.localtime(ts))] += 1
print("total rows:", sum(kinds.values()))
for d in sorted(per_day)[-5:]:
    print(f"  created {d}: {per_day[d]}")
print("  all-time created rows:", sum(per_day.values()))
print("  kinds:", ", ".join(f"{k}:{v}" for k, v in kinds.most_common(6)))
