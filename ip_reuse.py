"""How many attempts each session (= exit IP) serves, per hour."""
import collections
import json
import time

per = collections.defaultdict(lambda: [0, set(), 0])
for ln in open(r"C:\px-signup\cdp_live.jsonl", encoding="utf-8", errors="replace"):
    ln = ln.strip()
    if not ln:
        continue
    try:
        r = json.loads(ln)
    except Exception:
        continue
    lt = time.localtime(r.get("ts") or 0)
    key = f"{lt.tm_mon:02d}-{lt.tm_mday:02d} {lt.tm_hour:02d}"
    slot = per[key]
    slot[0] += 1
    slot[1].add(r.get("sess") or "?")
    if r.get("kind") == "created":
        slot[2] += 1

ranked = sorted(per.items())[-14:]
print(f"{'hour':12s} {'att':>5s} {'sess':>5s} {'per_sess':>8s} {'created':>7s}")
for k, (att, ses, cre) in ranked:
    print(f"{k:12s} {att:5d} {len(ses):5d} {att/len(ses):8.1f} {cre:7d}")
