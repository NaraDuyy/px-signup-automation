"""Find the purchase endpoint in the site's public JS bundles (no login needed)."""
import re

import requests

BASE = "https://vaultproxies.net"
seen, paths = set(), []
for page in ("/", "/pricing", "/dashboard"):
    try:
        html = requests.get(BASE + page, timeout=25).text
    except Exception:
        continue
    for m in re.finditer(r'/_next/static/[^"\']+\.js', html):
        p = m.group(0)
        if p not in seen:
            seen.add(p)
            paths.append(p)

print(f"bundles found={len(paths)}")
hits = set()
for p in paths[:80]:
    try:
        js = requests.get(BASE + p, timeout=25).text
    except Exception:
        continue
    for m in re.finditer(r'api/customer/[A-Za-z0-9_\-/{}]+', js):
        hits.add(m.group(0))
    for m in re.finditer(r'"(category_key|units|duration_days|pay_with_balance|renew[a-z_]*)"', js):
        hits.add("field:" + m.group(1))

for h in sorted(hits):
    print(" ", h)
