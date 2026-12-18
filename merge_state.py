import json, collections

base = r'C:/Users/ADMIN/Desktop/roblox-account-checker-capcha/'
st = {}
for l in open(base + 'results_now.jsonl', encoding='utf-8', errors='ignore'):
    l = l.strip()
    if not l:
        continue
    r = json.loads(l)
    if 'name' in r:
        st[r['name']] = r
with open(base + 'merged3_state.json', 'w', encoding='utf-8') as f:
    json.dump(st, f, indent=1)
print('rebuilt', len(st), dict(collections.Counter(v.get('final') for v in st.values())))
