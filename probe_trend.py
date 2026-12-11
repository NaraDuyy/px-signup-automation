import json, collections, datetime, os, sys
p = r"C:\px-signup\cdp_live.jsonl"
b = collections.defaultdict(lambda: collections.Counter())
with open(p, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        try:
            d = json.loads(line)
        except Exception:
            continue
        ts = d.get("ts") or d.get("time") or d.get("t") or d.get("when")
        k = d.get("kind") or "?"
        try:
            dt = datetime.datetime.fromtimestamp(ts) if isinstance(ts, (int, float)) \
                 else datetime.datetime.fromisoformat(str(ts).replace("Z", ""))
            key = dt.strftime("%m-%d %H")
        except Exception:
            key = "?"
        b[key][k] += 1
for k in sorted(b.keys()):
    c = b[k]; a = sum(c.values()); cr = c.get("created", 0)
    if a < 20:
        continue
    print(f"{k}  n={a:5d}  created={cr:4d} ({100.0*cr/a:5.2f}%)  refusal={c.get('refusal',0):5d}  hold={c.get('px_hold',0):4d}  gone={c.get('host_gone',0):5d}")
