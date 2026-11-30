"""Failure mix over the last hour, with the time each kind burns."""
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
recent = [r for r in rows if now - float(r.get("ts", 0)) < 3600]
if not recent:
    print("no attempts in the last hour")
    raise SystemExit

kinds = collections.Counter(r.get("kind") for r in recent)
print(f"last hour: {len(recent)} attempt(s), {len([r for r in recent if r.get('ok')])} record(s)")
for kind, n in kinds.most_common(8):
    ds = sorted(float(r.get("dur_s", 0)) for r in recent if r.get("kind") == kind)
    med = ds[len(ds) // 2] if ds else 0
    total_min = sum(ds) / 60.0
    print(f"  {kind:10s} n={n:4d} {100*n/len(recent):5.1f}%  median={med:6.1f}s  slot_minutes={total_min:7.0f}")

wasted = sum(float(r.get("dur_s", 0)) for r in recent if not r.get("ok"))
print(f"total slot-time in failed attempts: {wasted/3600:.2f} hours")
