"""List VaultProxies services: id, plan, created/expiry — no credentials printed."""
import pathlib

import requests

BASE = "https://vaultproxies.net"
key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    if line.strip().startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break

r = requests.get(BASE + "/api/customer/services", headers={"X-API-Key": key}, timeout=40)
print("GET /api/customer/services ->", r.status_code)
if r.ok:
    j = r.json()
    svcs = j.get("services", j if isinstance(j, list) else [])
    print("count:", len(svcs))
    for s in svcs:
        keep = {k: s.get(k) for k in (
            "id", "plan_key", "category", "status", "purchased_units", "unit",
            "gateway_host", "gateway_port", "start_at", "end_at",
            "remaining_gb", "used_gb", "via_reseller") if k in s}
        print(" ", keep)
        if len(keep) <= 3:
            print("   all keys:", sorted(s.keys()))
else:
    print(r.text[:200])
