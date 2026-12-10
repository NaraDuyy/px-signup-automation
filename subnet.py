import json, sys, collections
from datetime import datetime, timezone, timedelta
TZ = timezone(timedelta(hours=7))
path, day = sys.argv[1], sys.argv[2]
agg = collections.defaultdict(lambda: collections.Counter())
seen_sess = collections.defaultdict(set)
with open(path, "r", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if not line: continue
        try: r = json.loads(line)
        except Exception: continue
        ts = r.get("ts")
        if not isinstance(ts, (int, float)): continue
        if datetime.fromtimestamp(ts, TZ).date().isoformat() != day: continue
        ip = str(r.get("ip") or "")
        if not ip: continue
        net = ".".join(ip.split(".")[:2])
        agg[net][str(r.get("kind"))] += 1
        seen_sess[net].add(str(r.get("sess")))
print(f"{'net':10s} {'att':>7s} {'created':>7s} {'refusal':>8s} {'succ%':>6s} {'sess':>6s}")
tot = collections.Counter()
for net in sorted(agg, key=lambda n: -sum(agg[n].values())):
    c = agg[net]; a = sum(c.values()); cr = c.get("created", 0)
    tot.update(c)
    print(f"{net:10s} {a:7d} {cr:7d} {c.get('refusal',0):8d} {100*cr/a:6.2f} {len(seen_sess[net]):6d}")
a = sum(tot.values())
print(f"TOTAL      {a:7d} {tot.get('created',0):7d} {tot.get('refusal',0):8d} {100*tot.get('created',0)/a:6.2f}")
