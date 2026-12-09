"""Per-bucket attempts, distinct slots, and cycle time per window."""
import collections
import json
import os
import statistics
import time

p = r"C:\px-signup\cdp_live.jsonl"
rows = []
for ln in open(p, encoding="utf-8", errors="replace"):
    ln = ln.strip()
    if not ln:
        continue
    try:
        rows.append(json.loads(ln))
    except Exception:
        pass

now = time.time()
buckets = collections.defaultdict(list)
for r in rows:
    ts = r.get("ts") or 0
    if ts > now + 86400 or ts < now - 4 * 3600:
        continue
    b = int(ts // 600) * 600
    buckets[b].append(r)

print("bucket      att  slots  att/slot  dur_p50  created  top reasons")
for b in sorted(buckets)[-9:]:
    rs = buckets[b]
    slots = {r.get("slot") for r in rs}
    durs = [r.get("dur_s") or 0 for r in rs if (r.get("dur_s") or 0) > 0]
    created = sum(1 for r in rs if r.get("kind") == "created")
    c = collections.Counter(r.get("kind") for r in rs)
    top = ", ".join(f"{k}:{v}" for k, v in c.most_common(3))
    lab = time.strftime("%H:%M", time.localtime(b))
    print(f"{lab}  {len(rs):5d}  {len(slots):5d}  {len(rs)/max(1,len(slots)):7.1f}  "
          f"{statistics.median(durs) if durs else 0:6.1f}s  {created:6d}  {top}")
