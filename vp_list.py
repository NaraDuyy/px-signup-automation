"""List existing VaultProxies services, then renew dc_unlim only if none is active."""
import json
import pathlib

import requests

BASE = "https://vaultproxies.net"
key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    line = line.strip()
    if line.startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break
H = {"X-API-Key": key, "Content-Type": "application/json"}

svcs = []
for path in ("/api/customer/services", "/api/customer/service", "/api/customer/orders"):
    try:
        r = requests.get(BASE + path, headers=H, timeout=40)
        if r.ok:
            j = r.json()
            svcs = j.get("services") or j.get("data") or (j if isinstance(j, list) else [])
            print(f"GET {path} -> {r.status_code}, {len(svcs)} entries")
            break
        print(f"GET {path} -> {r.status_code}")
    except Exception as e:
        print(f"GET {path} -> {type(e).__name__}")

for s in svcs[:10]:
    print("  service:", {k: s.get(k) for k in
                         ("id", "category_key", "status", "expires_at",
                          "created_at", "units", "host", "port") if k in s})
