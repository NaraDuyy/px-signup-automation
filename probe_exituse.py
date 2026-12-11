import json, collections
p = r"C:\px-signup\cdp_live.jsonl"
per = collections.Counter()
created = collections.Counter()
with open(p, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        try:
            d = json.loads(line)
        except Exception:
            continue
        e = d.get("exit")
        if not e:
            continue
        per[e] += 1
        if d.get("kind") == "created":
            created[e] += 1
tot = sum(per.values())
print("distinct_exits=", len(per), "attempts=", tot, "avg_per_exit=", round(tot / max(1, len(per)), 1))
print("exits_with_any_create=", len(created))
# success rate vs how heavily an exit has been used
buckets = [("1-9", 0, 9), ("10-49", 10, 49), ("50-199", 50, 199), ("200+", 200, 10**9)]
for name, lo, hi in buckets:
    a = sum(n for e, n in per.items() if lo <= n <= hi)
    c = sum(created[e] for e, n in per.items() if lo <= n <= hi)
    ex = sum(1 for e, n in per.items() if lo <= n <= hi)
    rate = (100.0 * c / a) if a else 0.0
    print(f"  attempts/exit {name:7s} exits={ex:5d} attempts={a:7d} created={c:5d} rate={rate:.2f}%")
top = per.most_common(5)
print("busiest:", [(e, n) for e, n in top])
