"""Compare attempt durations in the dead window vs the healthy baseline."""
import json
import time

rows = []
for ln in open("cdp_live.jsonl", encoding="utf-8", errors="replace"):
    try:
        rows.append(json.loads(ln))
    except Exception:
        pass


def stats(h0, h1, label):
    rs = [r for r in rows if h0 <= time.localtime(float(r.get("ts", 0))).tm_hour < h1]
    if not rs:
        print(f"{label}: no rows")
        return
    d = sorted(float(r.get("dur_s", 0)) for r in rs)
    ok = sum(1 for r in rs if r.get("kind") == "created")
    at_cap = sum(1 for x in d if x >= 115)
    print(f"{label}: n={len(rs):5d} created={ok:4d} ({100*ok/len(rs):3.0f}%) "
          f"dur_p50={d[len(d)//2]:5.1f}s mean={sum(d)/len(d):5.1f}s "
          f"at_deadline={100*at_cap/len(d):4.1f}%")


# only the last 11 hours, so the empty window can't be diluted by earlier days
_cut = time.time() - 11 * 3600
rows = [r for r in rows if float(r.get("ts", 0)) > _cut]


stats(20, 24, "20:00-00:00 local (healthy)")
stats(0, 3, "00:00-03:00 local (healthy)")
stats(3, 7, "03:00-07:00 local (DEAD)")
stats(7, 10, "07:00-10:00 local (recovered)")
