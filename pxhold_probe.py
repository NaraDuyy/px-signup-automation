import json, collections, statistics, os, glob, re

p = r'C:\px-signup\cdp_live.jsonl'
kinds = collections.Counter()
durs = []
n = 0
last = None
today = collections.Counter()
with open(p, 'r', encoding='utf-8', errors='ignore') as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        try:
            r = json.loads(line)
        except Exception:
            continue
        n += 1
        k = r.get('kind')
        kinds[k] += 1
        d = r.get('dur_s')
        if isinstance(d, (int, float)):
            durs.append(d)
        ts = str(r.get('ts', ''))
        if ts.startswith('2026-12-10'):
            today[k] += 1
        last = r
print('lines', n)
print('kinds', kinds.most_common(10))
print('today', today.most_common(10))
if durs:
    durs.sort()
    print('dur n', len(durs), 'median', round(statistics.median(durs), 1),
          'p90', round(durs[int(len(durs) * 0.9)], 1), 'max', round(max(durs), 1))
print('last', json.dumps(last)[:300])

logs = sorted(glob.glob(r'C:\px-signup\failures\*.log'), key=os.path.getmtime, reverse=True)[:6]
print('refusal_logs', len(logs))
pat = re.compile(r'(rblx-challenge[^\r\n]{0,120}|Challenge is required[^\r\n]{0,80}|px-[a-z-]+:[^\r\n]{0,60}|_px3|sensor)', re.I)
seen = collections.Counter()
for lg in logs:
    try:
        txt = open(lg, 'r', encoding='utf-8', errors='ignore').read()
    except Exception:
        continue
    for m in pat.findall(txt):
        m = m.strip()[:90]
        seen[m] += 1
for m, c in seen.most_common(14):
    print('SIG', c, m)
print('newest', os.path.basename(logs[0]) if logs else 'none')
