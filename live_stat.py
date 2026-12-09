"""Count outcomes since the restart (last 30 min of cdp_live.jsonl)."""
import collections
import json
import time

rows = []
with open("cdp_live.jsonl", errors="ignore") as fh:
    for ln in fh:
        try:
            rows.append(json.loads(ln))
        except Exception:
            pass
cut = time.time() - 8 * 60
recent = [r for r in rows if (r.get("ts") or 0) > cut]
c = collections.Counter(r.get("kind") or "?" for r in recent)
print("rows in 8min:", len(recent))
for k, v in c.most_common():
    print(f"  {k:12s} {v}")
ok = [r for r in recent if r.get("ok")]
print("created:", len(ok))
for r in ok[-3:]:
    print("  ", r.get("user"), r.get("ip"), round(r.get("dur_s") or 0, 1))
