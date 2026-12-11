"""Report VaultProxies account state: balance, every service, and which are usable."""
import json
import pathlib
import re

import requests

BASE = "https://vaultproxies.net"
CAND = [pathlib.Path(r"C:\px-signup\keys.txt"),
        pathlib.Path(r"C:\px-signup\vaultproxies_key.txt"),
        pathlib.Path(r"C:\px-signup\old51378c\vaultproxies_key.txt")]

key = None
src = None
for p in CAND:
    if not p.exists():
        continue
    txt = p.read_text(encoding="utf-8", errors="replace")
    m = re.search(r"(VP_[A-Za-z0-9_\-]{8,})", txt)
    if m:
        key = m.group(1)
        src = str(p)
        break

print("key_source=%s found=%s" % (src, bool(key)))
if not key:
    raise SystemExit("no key")

H = {"X-API-Key": key, "Content-Type": "application/json"}

r = requests.get(BASE + "/api/customer/me", headers=H, timeout=30)
print("GET /me -> %s" % r.status_code)
if r.ok:
    j = r.json()
    print("  username=%s balance_cents=%s locked=%s wholesale=%s" % (
        j.get("username"), j.get("balance_cents"), j.get("balance_locked"), j.get("wholesale_pricing")))
else:
    print("  body:", r.text[:200])

for path in ("/api/customer/services", "/api/customer/service", "/api/customer/orders"):
    r = requests.get(BASE + path, headers=H, timeout=40)
    print("GET %s -> %s" % (path, r.status_code))
    if not r.ok:
        continue
    j = r.json()
    svcs = j.get("services") if isinstance(j, dict) else j
    if not isinstance(svcs, list):
        svcs = j.get("data") if isinstance(j.get("data"), list) else []
    print("  count=%d" % len(svcs))
    for s in svcs:
        info = {k: s.get(k) for k in ("id", "category_key", "plan_key", "status", "expires_at",
                                      "created_at", "purchased_units", "remaining_gb",
                                      "remaining_seconds", "host", "port") if k in s}
        print("   ", json.dumps(info, default=str)[:260])
    if svcs:
        print("  RAW_KEYS:", sorted(svcs[0].keys()))
    break
