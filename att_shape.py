"""Compare attempt shape between two days: count, duration, verdict mix, cost per account."""
import collections
import json
import statistics
import time

rows = []
for ln in open(r"C:\px-signup\cdp_live.jsonl", encoding="utf-8", errors="replace"):
    ln = ln.strip()
    if not ln:
        continue
    try:
        r = json.loads(ln)
    except Exception:
        continue
    lt = time.localtime(r.get("ts") or 0)
    rows.append((f"{lt.tm_mon:02d}-{lt.tm_mday:02d}", r))

for day in sorted({d for d, _ in rows})[-3:]:
    sub = [r for d, r in rows if d == day]
    if len(sub) < 50:
        continue
    kinds = collections.Counter(str(r.get("kind")) for r in sub)
    durs = [float(r.get("dur_s") or 0) for r in sub if (r.get("dur_s") or 0) > 0]
    durs.sort()

    def pct(p):
        return durs[int(len(durs) * p)] if durs else 0

    created = kinds.get("created", 0)
    print(f"== {day}  attempts={len(sub)} created={created}"
          f" ({100.0*created/max(1,len(sub)):.1f}%)  attempts_per_account="
          f"{(len(sub)/created if created else 0):.1f}")
    print(f"   dur p50={pct(.5):.0f}s p75={pct(.75):.0f}s p90={pct(.9):.0f}s")
    for k, v in kinds.most_common(7):
        d = [float(r.get("dur_s") or 0) for r in sub if str(r.get("kind")) == k and (r.get("dur_s") or 0) > 0]
        md = statistics.median(d) if d else 0
        print(f"   {k:12s} {v:5d} ({100.0*v/len(sub):4.0f}%)  median_dur={md:.0f}s")
