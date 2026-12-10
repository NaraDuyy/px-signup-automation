import json, sys, collections
from datetime import datetime, timezone, timedelta

TZ = timezone(timedelta(hours=7))  # Asia/Ho_Chi_Minh, the user's "today"

path = sys.argv[1] if len(sys.argv) > 1 else r"C:\px-signup\cdp_live.jsonl"
days = int(sys.argv[2]) if len(sys.argv) > 2 else 1

buckets = collections.Counter()      # (date, kind) -> n
ok_buckets = collections.Counter()   # date -> ok count
today = datetime.now(TZ).date()

bad = 0
total = 0
with open(path, "r", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if not line:
            continue
        total += 1
        try:
            rec = json.loads(line)
        except Exception:
            bad += 1
            continue
        ts = rec.get("ts")
        if not isinstance(ts, (int, float)):
            continue
        d = datetime.fromtimestamp(ts, TZ).date()
        if (today - d).days >= days:
            continue
        kind = str(rec.get("kind", "?"))
        buckets[(d.isoformat(), kind)] += 1
        if rec.get("ok") is True:
            ok_buckets[d.isoformat()] += 1

print(f"file={path}")
print(f"lines={total} unparsed={bad} today(local)={today.isoformat()}")
for (day, kind), n in sorted(buckets.items(), key=lambda kv: (kv[0][0], kv[0][1]), reverse=True):
    print(f"  {day}  {kind:24s} {n}")
print("ok_true_by_day:", dict(sorted(ok_buckets.items(), reverse=True)))
