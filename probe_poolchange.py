import json, collections, datetime
p = r"C:\px-signup\cdp_live.jsonl"
day_pref = collections.defaultdict(set)
day_ips = collections.defaultdict(set)
day_cnt = collections.Counter()
with open(p, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        try:
            d = json.loads(line)
        except Exception:
            continue
        ip = d.get("ip") or ""
        ts = d.get("ts") or d.get("time") or d.get("t")
        if not ip or ts is None:
            continue
        try:
            dt = datetime.datetime.fromtimestamp(ts) if isinstance(ts, (int, float)) \
                 else datetime.datetime.fromisoformat(str(ts).replace("Z", ""))
        except Exception:
            continue
        k = dt.strftime("%m-%d")
        day_pref[k].add(".".join(ip.split(".")[:2]))
        day_ips[k].add(ip)
        day_cnt[k] += 1
print("day        attempts  distinct_ips  distinct_/16   top /16")
for k in sorted(day_pref):
    prefs = day_pref[k]
    top = collections.Counter()
    for line_ip in day_ips[k]:
        top[".".join(line_ip.split(".")[:2])] += 1
    t = ", ".join(f"{p}={n}" for p, n in top.most_common(3))
    print(f"{k}  {day_cnt[k]:8d}  {len(day_ips[k]):12d}  {len(prefs):12d}   {t}")
