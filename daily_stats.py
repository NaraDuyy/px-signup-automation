import json, sys, collections
from datetime import datetime, timezone, timedelta

TZ = timezone(timedelta(hours=7))
path = sys.argv[1]
days = int(sys.argv[2]) if len(sys.argv) > 2 else 45

kinds = ["created", "refusal", "px_hold", "host_gone", "cdp_dead", "no_answer"]
per_day = collections.defaultdict(collections.Counter)
ip_by_day = collections.defaultdict(set)
sess_by_day = collections.defaultdict(set)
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
        d = datetime.fromtimestamp(ts, TZ).date()
        if (today - d).days >= days:
            continue
        k = str(r.get("kind", "other"))
        key = d.isoformat()
        per_day[key]["attempts"] += 1
        per_day[key][k] += 1
        if k == "created":
            ip_by_day[key].add(str(r.get("ip", "")))
            sess_by_day[key].add(str(r.get("sess", "")))

print("date\tattempts\tcreated\trefusal\tpx_hold\thost_gone\tcdp_dead\tno_answer\tip_per_created")
for key in sorted(per_day):
    c = per_day[key]
    created = c.get("created", 0)
    ipr = f"{len(ip_by_day[key])}" if created else "-"
    print(f"{key}\t{c['attempts']}\t{created}\t{c.get('refusal',0)}\t{c.get('px_hold',0)}\t"
          f"{c.get('host_gone',0)}\t{c.get('cdp_dead',0)}\t{c.get('no_answer',0)}\t{ipr}")
