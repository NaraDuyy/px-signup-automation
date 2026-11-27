import collections
import json
import time

rows = []
with open("cdp_live.jsonl", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if line:
            try:
                rows.append(json.loads(line))
            except Exception:
                pass
now = max(r["ts"] for r in rows)
w = [r for r in rows if now - r["ts"] <= 3600]
by = collections.defaultdict(list)
for r in w:
    by[r.get("kind")].append(float(r.get("dur_s") or 0))

print("last hour by kind (count, median dur_s):")
for k, v in sorted(by.items(), key=lambda kv: -len(kv[1])):
    v = sorted(v)
    med = v[len(v) // 2] if v else 0
    print("  %-10s n=%-3d median=%5.0fs total=%6.0fs" % (k, len(v), med, sum(v)))

px = by.get("px_hold", [])
na = by.get("no_answer", [])
if px:
    saved = (sum(na) / len(na) if na else 75) - (sum(px) / len(px))
    print("")
    print("px_hold avg=%.0fs vs no_answer avg=%.0fs -> saved ~%.0fs per aborted attempt"
          % (sum(px) / len(px), (sum(na) / len(na) if na else 0), saved))
