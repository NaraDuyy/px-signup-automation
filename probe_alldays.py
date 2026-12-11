import json, collections, datetime
p = r"C:\px-signup\cdp_live.jsonl"
day = collections.defaultdict(lambda: collections.Counter())
hour = collections.defaultdict(lambda: collections.Counter())
first = last = None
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
        except Exception:
            continue
        first = dt if first is None or dt < first else first
        last = dt if last is None or dt > last else last
        day[dt.strftime("%m-%d")][k] += 1
        hour[dt.strftime("%m-%d %H")][k] += 1
print("range:", first, "->", last)
print("== per day ==")
for k in sorted(day):
    c = day[k]; a = sum(c.values()); cr = c.get("created", 0)
    print(f"{k}  n={a:7d}  created={cr:6d} ({100.0*cr/max(1,a):6.2f}%)  refusal={c.get('refusal',0):7d}  hold={c.get('px_hold',0):5d}  gone={c.get('host_gone',0):6d}")
print("== best hours ==")
rows = []
for k, c in hour.items():
    a = sum(c.values()); cr = c.get("created", 0)
    if a >= 200:
        rows.append((100.0 * cr / a, a, cr, k))
rows.sort(reverse=True)
for r, a, cr, k in rows[:10]:
    print(f"  {k}  n={a:5d} created={cr:5d} rate={r:.2f}%")
print("== worst recent hours ==")
for r, a, cr, k in rows[-5:]:
    print(f"  {k}  n={a:5d} created={cr:5d} rate={r:.2f}%")
