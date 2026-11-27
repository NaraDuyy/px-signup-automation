"""Are cdp_dead events organic, or clustered at fleet restarts?"""
import collections
import json
import time
from datetime import datetime

rows = []
with open("cdp_live.jsonl", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if line:
            try:
                rows.append(json.loads(line))
            except Exception:
                pass

dead = [r for r in rows if r.get("kind") == "cdp_dead"]
print("total cdp_dead:", len(dead), "of", len(rows), "attempts")

buckets = collections.Counter(int(r["ts"]) // 10 * 10 for r in dead)
clusters = sorted(buckets.items(), key=lambda kv: -kv[1])[:8]
print("")
print("largest 10-second clusters of cdp_dead:")
for ts, n in clusters:
    print("  %s  n=%d" % (datetime.fromtimestamp(ts).strftime("%H:%M:%S"), n))

multi = sum(n for ts, n in buckets.items() if n >= 3)
single = sum(n for ts, n in buckets.items() if n < 3)
print("")
print("deaths inside clusters of >=3 within 10s: %d" % multi)
print("isolated deaths (<=2 in 10s):            %d" % single)

# how many distinct slots die together
big = [(ts, n) for ts, n in buckets.items() if n >= 4]
print("clusters with >=4 simultaneous deaths:", len(big))
