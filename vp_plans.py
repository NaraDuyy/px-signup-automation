"""What pool classes VaultProxies sells, and at what price."""
import pathlib

import requests

BASE = "https://vaultproxies.net"
key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    if line.strip().startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break

for path in ("/api/plans", "/api/customer/plans", "/api/products", "/api/pricing"):
    try:
        r = requests.get(BASE + path, headers={"X-API-Key": key}, timeout=25)
    except Exception as exc:
        print(path, "->", type(exc).__name__)
        continue
    if r.status_code != 200:
        print(path, "->", r.status_code)
        continue
    try:
        j = r.json()
    except Exception:
        print(path, "-> non-json")
        continue
    rows = j if isinstance(j, list) else j.get("plans") or j.get("products") or j.get("data") or []
    print(path, "items:", len(rows))
    for p in rows[:12]:
        if isinstance(p, dict):
            print("   ", {k: p[k] for k in p if k in
                          ("id", "key", "name", "category", "price", "unit", "country", "type")})
    break
