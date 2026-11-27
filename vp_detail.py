"""Service detail: gateway, credentials (masked), expiry."""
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

for path in ("/api/customer/services/10730", "/api/customer/services"):
    r = requests.get(BASE + path, headers=H, timeout=40)
    print(f"GET {path} -> {r.status_code}")
    if not r.ok:
        continue
    j = r.json()
    if isinstance(j, dict) and "services" in j:
        j = next((s for s in j["services"] if s.get("id") == 10730), j)
    if isinstance(j, dict):
        safe = {}
        for k, v in j.items():
            if k in ("password",):
                safe[k] = "set" if v else "MISSING"
            elif k in ("username",):
                safe[k] = (v[:4] + "…" + v[-4:]) if isinstance(v, str) and len(v) > 8 else v
            else:
                safe[k] = v
        print(json.dumps(safe)[:900])
    break
