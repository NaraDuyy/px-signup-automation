import json, sys, collections
from datetime import datetime, timezone, timedelta
TZ = timezone(timedelta(hours=7))
path, day = sys.argv[1], sys.argv[2]
keys = collections.Counter(); shown = 0
with open(path, "r", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if not line: continue
        try: r = json.loads(line)
        except Exception: continue
        ts = r.get("ts")
        if not isinstance(ts, (int, float)): continue
        if datetime.fromtimestamp(ts, TZ).date().isoformat() != day: continue
        k = str(r.get("kind"))
        if k in ("refusal", "created", "px_hold"):
            keys[(k, tuple(sorted(r.keys())))] += 1
        if k == "refusal" and shown < 3:
            print("REFUSAL:", json.dumps({kk: (str(vv)[:200]) for kk, vv in r.items()})[:800])
            shown += 1
for (k, ks), n in keys.most_common(6):
    print(f"{n:6d}  {k}  keys={ks}")
