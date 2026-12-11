import json, collections
p = r"C:\px-signup\cdp_live.jsonl"
recs = []
with open(p, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        try:
            d = json.loads(line)
        except Exception:
            continue
        recs.append(d)
recs = recs[-6000:]
by = collections.defaultdict(set)
kinds = collections.Counter()
for d in recs:
    s = d.get("sess")
    e = d.get("exit")
    if s and e:
        by[s].add(e)
    kinds[d.get("kind")] += 1
one = sum(1 for v in by.values() if len(v) == 1)
multi = sum(1 for v in by.values() if len(v) > 1)
print("recent_records=", len(recs))
print("sessions=", len(by), "one_exit=", one, "multi_exit=", multi)
print("max_distinct_exits_in_one_session=", max((len(v) for v in by.values()), default=0))
print("kinds=", dict(kinds.most_common(6)))
worst = sorted(by.items(), key=lambda kv: -len(kv[1]))[:3]
for s, v in worst:
    print("  sess", s, "exits", len(v))
