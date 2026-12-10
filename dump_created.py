import json, sys
from datetime import datetime, timezone, timedelta
TZ = timezone(timedelta(hours=7))
path = sys.argv[1]
today = datetime.now(TZ).date()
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
            print(f"{ts}\t{r.get('user','')}\t{r.get('ip','')}\t{r.get('sess','')}\t{r.get('exit','')}")
