import json, collections, datetime

rows = []
with open(r"C:\px-signup\cdp_live.jsonl", "r", encoding="utf-8", errors="ignore") as f:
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
now = rows[-1]["ts"]

print("bucket  attempts slots  s0  s1-3  s4-6  s7+   kinds")
for back in range(80, -10, -10):
    lo = now - back * 60
    hi = lo + 600
    rs = [r for r in rows if lo <= r["ts"] < hi]
    if not rs:
        continue
    per = collections.Counter(r.get("slot") for r in rs)
    allslots = set(per)
    n1 = sum(1 for s in allslots if per[s] == 1)
    n2 = sum(1 for s in allslots if 2 <= per[s] <= 3)
    n3 = sum(1 for s in allslots if 4 <= per[s] <= 6)
    n4 = sum(1 for s in allslots if per[s] >= 7)
    kinds = collections.Counter(r.get("kind") for r in rs)
    t = datetime.datetime.fromtimestamp(lo).strftime("%H:%M")
    print("%s  %5d  %4d  %3d  %4d  %4d  %4d   %s" % (t, len(rs), len(allslots), n1, n2, n3, n4, dict(kinds)))
