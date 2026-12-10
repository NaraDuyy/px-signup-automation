import json, sys, collections
from datetime import datetime, timezone, timedelta
from datetime import date as _date

TZ = timezone(timedelta(hours=7))
path = sys.argv[1]

want = {}
for a in sys.argv[2:]:
    want[a] = collections.Counter()

day_ip = collections.defaultdict(set)
day_created_ip = collections.defaultdict(set)
day_refusal_ip = collections.defaultdict(set)
samples = []
keysets = collections.Counter()

with open(path, "r", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if not line:
            continue
        try:
            r = json.loads(line)
        except Exception:
            continue
        ts = r.get("ts")
        if not isinstance(ts, (int, float)):
            continue
        d = datetime.fromtimestamp(ts, TZ).date().isoformat()
        k = str(r.get("kind", "other"))
        ip = str(r.get("ip", ""))
        if d in want:
            want[d][k + ("|ok" if r.get("ok") is True else "|bad")] += 1
            keysets[tuple(sorted(r.keys()))] += 1
            if ip:
                day_ip[d].add(ip)
                if k == "created":
                    day_created_ip[d].add(ip)
                if k == "refusal":
                    day_refusal_ip[d].add(ip)
            if k == "refusal" and len([s for s in samples if s[0] == d]) < 2:
                samples.append((d, json.dumps(r)[:600]))

for d in sorted(want):
    print(f"== {d}: attempts_kinds={dict(want[d].most_common(6))}")
    print(f"   distinct_ips_all={len(day_ip[d])} created_ips={len(day_created_ip[d])} refusal_ips={len(day_refusal_ip[d])}")

ds = sorted(want)
if len(ds) >= 2:
    a, b = ds[0], ds[1]
    inter = day_created_ip[a] & day_refusal_ip[b]
    print(f"== IP overlap: created on {a} ({len(day_created_ip[a])} ips) with refusing on {b} ({len(day_refusal_ip[b])} ips) = {len(inter)}")
    print(f"== IP overlap: all {a} ∩ all {b} = {len(day_ip[a] & day_ip[b])}")

print("== refusal samples:")
for d, s in samples:
    print(f"   [{d}] {s}")

print("== key sets seen (top 3):")
for ks, n in keysets.most_common(3):
    print(f"   {n:6d}  {ks}")
