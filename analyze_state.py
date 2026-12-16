import json, sys, collections

p = sys.argv[1] if len(sys.argv) > 1 else 'v_state.json'
d = json.load(open(p, encoding='utf-8'))
c = collections.Counter(v.get('final') for v in d.values())
tot = sum(c.values())
print('TOTAL', tot, dict(c))
jw = c.get('joined_world', 0)
af = c.get('auth_fail', 0)
print('join/total %.1f%%  join/(non-auth) %s' % (100.0 * jw / max(tot, 1), ('%.1f%%' % (100.0 * jw / max(tot - af, 1))) if tot > af else '-'))
w = collections.Counter(v.get('w') for v in d.values())
print('by w:', dict(sorted(w.items(), key=lambda x: str(x[0]))))
recent = sorted(d.values(), key=lambda r: r.get('ts', ''), reverse=True)[:14]
for r in recent:
    print(' ', r.get('ts'), r.get('w'), r.get('final'), 'holds=' + str(r.get('holds')), r.get('name'), 'ip=' + str(r.get('ip')))
