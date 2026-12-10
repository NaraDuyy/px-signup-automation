import json, sys, collections
from datetime import datetime, timezone, timedelta
TZ = timezone(timedelta(hours=7))
path = sys.argv[1]
today = datetime.now(TZ).date()
users = []
recs = 0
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
        if datetime.fromtimestamp(ts, TZ).date() != today:
            continue
        if str(r.get("kind")) == "created":
            recs += 1
            users.append(str(r.get("user", "")))
c = collections.Counter(users)
dupes = {u: n for u, n in c.items() if n > 1 and u}
print(f"created_records={recs} distinct_users={len(c)} dupes={len(dupes)}")
if dupes:
    print("top_dupes:", sorted(dupes.items(), key=lambda kv: -kv[1])[:5])
print("empty_user_rows:", c.get("", 0))
