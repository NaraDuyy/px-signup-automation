import json, sys, collections
from datetime import datetime, timezone, timedelta
TZ = timezone(timedelta(hours=7))
path, day = sys.argv[1], sys.argv[2]
per_ip = collections.defaultdict(lambda: collections.Counter())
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
        c = per_ip[ip]
        c["att"] += 1
        if r.get("kind") == "created": c["created"] += 1
        if r.get("kind") == "refusal": c["refusal"] += 1
n_ips = len(per_ip)
att = sum(c["att"] for c in per_ip.values())
print(f"ips={n_ips} attempts={att} avg_att_per_ip={att/max(1,n_ips):.2f}")
buckets = collections.defaultdict(lambda: collections.Counter())
for ip, c in per_ip.items():
    b = c["att"] if c["att"] <= 3 else (">3" if c["att"] <= 6 else ">6")
    buckets[b]["ips"] += 1; buckets[b]["att"] += c["att"]; buckets[b]["created"] += c["created"]
print(f"{'att_per_ip':12s} {'ips':>6s} {'att':>7s} {'created':>7s} {'succ%':>6s}")
for b in sorted(buckets, key=str):
    c = buckets[b]
    print(f"{str(b):12s} {c['ips']:6d} {c['att']:7d} {c['created']:7d} {100*c['created']/c['att']:6.2f}")
