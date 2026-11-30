"""Per-10-minute breakdown of THIS box's attempts, by outcome kind.

Answers: when the second host ran, what actually got worse here — fewer
attempts, or more of a particular failure?
"""
import collections
import json
import time

rows = []
for ln in open("cdp_live.jsonl", encoding="utf-8", errors="replace"):
    try:
        rows.append(json.loads(ln))
    except Exception:
        pass

now = time.time()
cut = now - 110 * 60
rows = [r for r in rows if float(r.get("ts", 0)) > cut]

buckets = collections.defaultdict(list)
for r in rows:
    ts = float(r.get("ts", 0))
    slot = int((ts - cut) // 600)          # 10-minute buckets
    buckets[slot].append(r)

for slot in sorted(buckets):
    rs = buckets[slot]
    n = len(rs)
    if n < 5:
        continue
    ok = sum(1 for r in rs if r.get("kind") == "created")
    kinds = collections.Counter(r.get("kind") for r in rs if r.get("kind") != "created")
    durs = sorted(float(r.get("dur_s", 0)) for r in rs if r.get("kind") == "created")
    med = durs[len(durs) // 2] if durs else 0
    t0 = time.strftime("%H:%M", time.localtime(cut + slot * 600))
    top = ", ".join(f"{k}:{v}" for k, v in kinds.most_common(3))
    print(f"{t0} attempts={n:4d} created={ok:4d} ({100*ok/n:4.0f}%) dur_p50={med:5.1f}s  {top}")
