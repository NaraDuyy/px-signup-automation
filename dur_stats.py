"""Duration distribution per outcome: how long do successes actually take?

If successes finish by ~85-100s, a stalled attempt does not need 150-170s of
slot time before we give up -- cutting it loses almost no wins.
"""
import collections
import json

import sys
import time

MINUTES = int(sys.argv[1]) if len(sys.argv) > 1 else 0
CUT = time.time() - MINUTES * 60 if MINUTES else 0

rows = []
for ln in open("cdp_live.jsonl", encoding="utf-8", errors="replace"):
    try:
        r = json.loads(ln)
    except Exception:
        continue
    if CUT and float(r.get("ts") or 0) < CUT:
        continue
    rows.append(r)
if MINUTES:
    print(f"(only attempts from the last {MINUTES} min)")

by = collections.defaultdict(list)
for r in rows:
    d = float(r.get("dur_s") or 0)
    if d > 0:
        by[r.get("kind", "?")].append(d)


def pct(v, p):
    v = sorted(v)
    i = min(len(v) - 1, max(0, int(len(v) * p)))
    return v[i]


print(f"{'kind':<12}{'n':>6}{'p50':>8}{'p90':>8}{'p95':>8}{'p99':>8}{'max':>8}")
for k in sorted(by, key=lambda x: -len(by[x])):
    v = by[k]
    print(f"{k:<12}{len(v):>6}{pct(v,.5):>8.1f}{pct(v,.9):>8.1f}"
          f"{pct(v,.95):>8.1f}{pct(v,.99):>8.1f}{max(v):>8.1f}")

tot = sum(len(v) for v in by.values())
slow_wins = sum(1 for d in by.get("created", []) if d > 100)
print(f"\ntotal={tot} created={len(by.get('created', []))}")
print(f"successes slower than 100s: {slow_wins} "
      f"({100*slow_wins/max(1,len(by.get('created', []))):.1f}% of wins)")
stalled = sum(len(v) for k, v in by.items() if k != "created")
stalled_slow = sum(1 for k, v in by.items() if k != "created" for d in v if d > 100)
print(f"non-success attempts over 100s: {stalled_slow} of {stalled} "
      f"({100*stalled_slow/max(1,stalled):.1f}%)")
