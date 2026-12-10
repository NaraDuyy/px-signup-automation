import json, sys, collections
from datetime import datetime, timezone, timedelta
TZ = timezone(timedelta(hours=7))
path = sys.argv[1]
days = set(sys.argv[2:])
h = collections.defaultdict(lambda: collections.Counter())
with open(path, "r", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if not line: continue
        try: r = json.loads(line)
        except Exception: continue
        ts = r.get("ts")
        if not isinstance(ts, (int, float)): continue
        dt = datetime.fromtimestamp(ts, TZ)
        d = dt.date().isoformat()
        if d not in days: continue
        k = str(r.get("kind", "other"))
        h[(d, dt.hour)][k] += 1
for (d, hh) in sorted(h):
    c = h[(d, hh)]
    a = sum(c.values())
    print(f"{d} {hh:02d} att={a:6d} created={c.get('created',0):5d} refusal={c.get('refusal',0):6d} px_hold={c.get('px_hold',0):6d} other={c.get('other',0):6d} gone={c.get('host_gone',0):5d}")
