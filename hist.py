"""30-minute history from cdp_live.jsonl, so overnight gaps are visible."""
import collections
import json
import sys
import time

back_h = float(sys.argv[1]) if len(sys.argv) > 1 else 12
rows = []
for ln in open("cdp_live.jsonl", encoding="utf-8", errors="replace"):
    try:
        rows.append(json.loads(ln))
    except Exception:
        pass

cut = time.time() - back_h * 3600
rows = [r for r in rows if float(r.get("ts", 0)) > cut]
b = collections.defaultdict(list)
for r in rows:
    ts = float(r.get("ts", 0))
    b[int(ts // 1800) * 1800].append(r)

print(f"rows={len(rows)} covering {back_h:.0f}h")
keys = sorted(b)
prev = None
for k in keys:
    rs = b[k]
    ok = sum(1 for r in rs if r.get("kind") == "created")
    kinds = collections.Counter(r.get("kind") for r in rs if r.get("kind") != "created")
    top = ", ".join(f"{a}:{c}" for a, c in kinds.most_common(3))
    gap = ""
    if prev is not None and k - prev > 1800:
        gap = f"   <<< GAP {(k - prev) / 60:.0f} min with no rows"
    print(f"{time.strftime('%H:%M', time.localtime(k))} attempts={len(rs):4d} "
          f"created={ok:4d} ({100 * ok / max(1, len(rs)):3.0f}%)  {top}{gap}")
    prev = k
