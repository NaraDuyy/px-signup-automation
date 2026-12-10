import json, collections, os, glob, datetime, statistics

p = r'C:\px-signup\cdp_live.jsonl'
by_hour = collections.Counter()
created_dur = []
hold_dur = []
first_hold = None
with open(p, 'r', encoding='utf-8', errors='ignore') as f:
    for line in f:
        try:
            r = json.loads(line)
        except Exception:
            continue
        ts = r.get('ts')
        k = r.get('kind')
        if not isinstance(ts, (int, float)):
            continue
        dt = datetime.datetime.utcfromtimestamp(ts)
        if k == 'px_hold':
            by_hour[dt.strftime('%m-%d %H')] += 1
            if first_hold is None or ts < first_hold:
                first_hold = ts
            if isinstance(r.get('dur_s'), (int, float)):
                hold_dur.append(r['dur_s'])
        elif k == 'created' and isinstance(r.get('dur_s'), (int, float)):
            created_dur.append(r['dur_s'])

print('first_px_hold_utc', datetime.datetime.utcfromtimestamp(first_hold).strftime('%Y-%m-%d %H:%M') if first_hold else None)
print('hold_hours_top', by_hour.most_common(12))
if hold_dur:
    hold_dur.sort()
    print('hold_dur median', round(statistics.median(hold_dur), 1), 'p90', round(hold_dur[int(len(hold_dur) * 0.9)], 1))
if created_dur:
    created_dur.sort()
    print('created_dur median', round(statistics.median(created_dur), 1), 'n', len(created_dur))

names = collections.Counter()
for lg in glob.glob(r'C:\px-signup\failures\*.log'):
    b = os.path.basename(lg)
    for tag in ('px_hold', 'refusal', 'no_answer', 'host_gone', 'other'):
        if tag in b:
            names[tag] += 1
            break
print('log_kinds', names.most_common())

cand = sorted(glob.glob(r'C:\px-signup\failures\*px_hold*.log'), key=os.path.getmtime, reverse=True)
print('hold_logs', len(cand))
if cand:
    txt = open(cand[0], 'r', encoding='utf-8', errors='ignore').read()
    print('=== newest hold log', os.path.basename(cand[0]), len(txt), 'bytes')
    print(txt[:2600])
