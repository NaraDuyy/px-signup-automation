import json, collections, sys

path = r"C:\px-signup\cdp_live.jsonl"
rows = []
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        try:
            rows.append(json.loads(line))
        except Exception:
            pass

rows = [r for r in rows if isinstance(r.get("ts"), (int, float))]
rows.sort(key=lambda r: r["ts"])
tail = rows[-1500:]
now = tail[-1]["ts"]
import datetime
print("last_ts=%s rows_total=%d" % (datetime.datetime.fromtimestamp(now).strftime("%H:%M:%S"), len(rows)))

# bucket by minute on the host timestamps
buckets = collections.OrderedDict()
for r in tail:
    b = datetime.datetime.fromtimestamp(r["ts"]).strftime("%H:%M")
    buckets.setdefault(b, collections.Counter())[r.get("kind", "?")] += 1

for b in list(buckets)[-6:]:
    c = buckets[b]
    print("  %s  total=%d  %s" % (b, sum(c.values()), dict(c)))

created = [r for r in tail if r.get("ok")]
print("created_in_tail=%d" % len(created))
for r in created[-5:]:
    print("  %s %s %s" % (r.get("ts"), r.get("user"), r.get("ip")))
