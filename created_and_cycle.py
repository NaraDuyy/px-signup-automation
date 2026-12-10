import json, collections, datetime, statistics, io

path = r"C:\px-signup\cdp_live.jsonl"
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
print("rows_total=%d" % len(rows))

ok = [r for r in rows if r.get("ok")]
print("created_total_in_jsonl=%d" % len(ok))
today = datetime.date.today()
ok_today = [r for r in ok if datetime.datetime.fromtimestamp(r["ts"]).date() == today]
print("created_today=%d" % len(ok_today))
for r in ok_today[-10:]:
    print("   %s  %s  %s  %.0fs" % (datetime.datetime.fromtimestamp(r["ts"]).strftime("%H:%M:%S"),
                                    r.get("user"), r.get("ip"), r.get("dur_s") or 0))

now = rows[-1]["ts"]
recent = [r for r in rows if r["ts"] >= now - 3600]

# per-10-minute bucket: attempts, distinct slots, gap p50, attempt duration p50
buckets = collections.defaultdict(list)
for r in recent:
    t = datetime.datetime.fromtimestamp(r["ts"])
    key = t.strftime("%H:") + ("0" if t.minute < 30 else "3")
    buckets[key].append(r)
print("--- last hour, 30-min buckets ---")
for k in sorted(buckets):
    rs = buckets[k]
    slots = collections.defaultdict(list)
    for r in rs:
        slots[r.get("slot")].append(r)
    gaps = []
    for s, arr in slots.items():
        for a, b in zip(arr, arr[1:]):
            gaps.append(b["ts"] - a["ts"])
    durs = sorted([r.get("dur_s") or 0 for r in rs])
    gap_med = statistics.median(gaps) if gaps else 0
    dur_med = statistics.median(durs) if durs else 0
    rate = len(rs) / 30.0
    print("  %s attempts=%d  slots=%d  %d/min  gap_p50=%.0fs  dur_p50=%.0fs  durs_p10=%.0f p90=%.0f"
          % (k, len(rs), len(slots), round(rate, 1), gap_med, dur_med,
             durs[int(len(durs) * 0.1)] if durs else 0, durs[int(len(durs) * 0.9)] if durs else 0))
