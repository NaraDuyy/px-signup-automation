"""Compare throughput before vs after the px_hold fail-fast change."""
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


def window(lo_min, hi_min):
    a = [r for r in rows if lo_min * 60 <= now - r["ts"] < hi_min * 60]
    c = [r for r in a if r.get("kind") == "created"]
    hours = (hi_min - lo_min) / 60.0
    kinds = collections.Counter(r.get("kind") for r in a)
    return len(a), len(c), (len(c) / len(a) * 100 if a else 0), len(c) / hours, kinds


print("post-change (fleet restarted, px_hold active):")
for lo, hi in ((0, 5), (0, 10), (0, 20)):
    n, c, p, rate, k = window(lo, hi)
    print("  %2d-%2d min ago: attempts=%-3d created=%-3d success=%5.1f%%  %.1f created/h  %s"
          % (lo, hi, n, c, p, rate, dict(k.most_common(4))))

print("")
print("pre-change:")
for lo, hi in ((20, 50), (50, 110), (110, 200)):
    n, c, p, rate, k = window(lo, hi)
    print("  %3d-%3d min ago: attempts=%-3d created=%-3d success=%5.1f%%  %.1f created/h  %s"
          % (lo, hi, n, c, p, rate, dict(k.most_common(3))))
