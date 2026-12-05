"""Report ASN/org of one line from each provider, credentials masked."""
import json
import os
import re

import requests

base = os.path.dirname(os.path.abspath(__file__))
rows = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]

vp = next((r for r in rows if "vaultproxies" in r), None)
cp = next((r for r in rows if "coldproxy" in r), None)

for tag, line in (("vaultproxies", vp), ("coldproxy", cp)):
    if not line:
        print(f"{tag}: no line")
        continue
    host = re.search(r"@([^:/@]+)", line)
    host = host.group(1) if host else "?"
    try:
        r = requests.get("https://ipinfo.io/json", proxies={"http": line, "https": line}, timeout=30)
        d = r.json()
        org = d.get("org", "")
        print(f"{tag}: host={host} ip={d.get('ip')} org={org} city={d.get('city')} region={d.get('region')}")
    except Exception as e:
        print(f"{tag}: host={host} ERR {type(e).__name__}: {str(e)[:90]}")
