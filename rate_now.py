import collections
import json
import time

rows = []
with open("cdp_live.jsonl", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if not line:
            continue
        try:
            rows.append(json.loads(line))
        except Exception:
            pass
if not rows:
    print("no rows")
    raise SystemExit
now = max(r["ts"] for r in rows)


def win(m):
    a = [r for r in rows if now - r["ts"] <= m * 60]
    c = [r for r in a if r.get("kind") == "created"]
    kinds = collections.Counter(r.get("kind") for r in a)
    durs = sorted(r.get("dur_s", 0) for r in c)
    med = durs[len(durs) // 2] if durs else 0
    return len(a), len(c), (len(c) / len(a) * 100 if a else 0), (len(c) / m * 60 if m else 0), med, kinds


for m in (15, 30, 60, 180):
    n, c, p, rate, med, k = win(m)
    top = dict(k.most_common(4))
    print("%3dm attempts=%-4d created=%-4d success=%5.1f%% rate=%6.1f/h median=%4.0fs %s"
          % (m, n, c, p, rate, med, top))
print("latest row age (s):", round(time.time() - now))
