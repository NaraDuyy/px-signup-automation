"""Show the active VaultProxies service's connection fields (credentials masked)."""
import pathlib

import requests

key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    line = line.strip()
    if line.startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break

r = requests.get("https://vaultproxies.net/api/customer/services",
                 headers={"X-API-Key": key}, timeout=25).json()
for s in r.get("services", []):
    if s.get("status") != "active":
        continue
    print("service", s.get("id"))
    for kk, v in (s.get("credentials") or {}).items():
        sv = str(v)
        if kk.lower() in ("password", "username"):
            sv = sv[:8] + "***"
        print("  %-14s %s" % (kk, sv[:70]))
