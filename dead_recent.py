"""Recent window: outcome mix, cluster analysis, and created/hour."""
import collections
import json
import sys
import time

mins = int(sys.argv[1]) if len(sys.argv) > 1 else 20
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
w = [r for r in rows if now - r["ts"] <= mins * 60]
if not w:
    print("no rows")
    raise SystemExit

kinds = collections.Counter(r.get("kind") for r in w)
hours = mins / 60.0
created = kinds.get("created", 0)
print("last %d min: attempts=%d created=%d success=%.1f%% rate=%.0f/h"
      % (mins, len(w), created, created / len(w) * 100, created / hours))
print("kinds:", dict(kinds.most_common()))

dead = [r for r in w if r.get("kind") == "cdp_dead"]
buckets = collections.Counter(int(r["ts"]) // 10 * 10 for r in dead)
big = {ts: n for ts, n in buckets.items() if n >= 3}
print("cdp_dead=%d, in clusters>=3 within 10s: %d, biggest cluster: %s"
      % (len(dead), sum(big.values()), max(big.values()) if big else 0))
