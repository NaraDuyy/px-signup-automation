import json, collections, datetime, os
p = r"C:\px-signup\cdp_live.jsonl"
if not os.path.exists(p):
    print("no jsonl"); raise SystemExit
n = 0
first = None
buckets = collections.defaultdict(lambda: collections.Counter())
with open(p, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        try:
            d = json.loads(line)
        except Exception:
            continue
        n += 1
        if first is None:
            first = d
        ts = d.get("ts") or d.get("time") or d.get("t")
        kind = d.get("kind") or d.get("result") or "?"
        try:
            if isinstance(ts, (int, float)):
                dt = datetime.datetime.fromtimestamp(ts)
            else:
                dt = datetime.datetime.fromisoformat(str(ts).replace("Z", ""))
            key = dt.strftime("%m-%d %H")
        except Exception:
            key = "?"
        buckets[key][kind] += 1
print("records=", n)
print("schema=", sorted(first.keys())[:14] if isinstance(first, dict) else type(first))
keys = sorted(buckets.keys())[-14:]
for k in keys:
    c = buckets[k]
    tot = sum(c.values())
    print(f"{k}  total={tot:5d}  created={c.get('created',0):4d}  refusal={c.get('refusal',0):5d}  host_gone={c.get('host_gone',0):5d}  px_hold={c.get('px_hold',0):4d}")
