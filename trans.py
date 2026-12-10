import json, sys, collections
from datetime import datetime, timezone, timedelta
TZ = timezone(timedelta(hours=7))
path, day, h0, h1 = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
agg = collections.defaultdict(lambda: collections.Counter())
with open(path, "r", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if not line: continue
        try: r = json.loads(line)
        except Exception: continue
        ts = r.get("ts")
        if not isinstance(ts, (int, float)): continue
        dt = datetime.fromtimestamp(ts, TZ)
        if dt.date().isoformat() != day or not (h0 <= dt.hour < h1): continue
        key = dt.strftime("%H:") + f"{(dt.minute//10)*10:02d}"
        agg[key][str(r.get("kind"))] += 1
for k in sorted(agg):
    c = agg[k]; a = sum(c.values())
    print(f"{k} att={a:5d} created={c.get('created',0):4d} refusal={c.get('refusal',0):5d} px_hold={c.get('px_hold',0):5d} other={c.get('other',0):5d} gone={c.get('host_gone',0):4d} noans={c.get('no_answer',0):4d}")
