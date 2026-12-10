import json, collections, datetime, sys, statistics

path = sys.argv[1] if len(sys.argv) > 1 else r"C:\px-signup\cdp_live.jsonl"
rows = []
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        try:
            r = json.loads(line)
        except Exception:
            continue
        if isinstance(r.get("ts"), (int, float)):
            rows.append(r)
rows.sort(key=lambda r: r["ts"])
print("path=%s" % path)
print("rows=%d" % len(rows))
if not rows:
    raise SystemExit(0)
print("created=%d" % sum(1 for r in rows if r.get("ok")))
print("first=%s last=%s" % (datetime.datetime.fromtimestamp(rows[0]["ts"]).strftime("%H:%M:%S"),
                            datetime.datetime.fromtimestamp(rows[-1]["ts"]).strftime("%H:%M:%S")))
mins = collections.defaultdict(list)
for r in rows:
    mins[datetime.datetime.fromtimestamp(r["ts"]).strftime("%H:%M")].append(r)
print("--- per minute ---")
for m in sorted(mins):
    rs = mins[m]
    kinds = collections.Counter(r.get("kind") for r in rs)
    durs = sorted([r.get("dur_s") or 0 for r in rs])
    print("  %s n=%-3d p50=%2.0fs slots=%-2d %s" % (m, len(rs), statistics.median(durs), len(set(r.get("slot") for r in rs)), dict(kinds)))
print("--- kinds ---")
print(dict(collections.Counter(r.get("kind") for r in rows)))
