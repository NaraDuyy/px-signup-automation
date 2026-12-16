import json, sys, collections


def okey(ts):
    try:
        hh, mm = int(ts[:2]), int(ts[3:5])
    except Exception:
        return -1
    return (hh if hh >= 14 else hh + 24) * 60 + mm


p = sys.argv[1]
cut = sys.argv[2] if len(sys.argv) > 2 else '01:40'
cm = okey(cut + ':00')
d = json.load(open(p, encoding='utf-8'))
rows = [(v.get('ts', ''), v.get('w'), v.get('final'), v.get('holds'), v.get('name'), v.get('ip'))
        for v in d.values() if okey(v.get('ts', '')) >= cm]
rows.sort(key=lambda r: okey(r[0]))
c = collections.Counter(r[2] for r in rows)
print('AFTER', cut, 'n=' + str(len(rows)), dict(c))
for r in rows[-40:]:
    print(' ', *r)
