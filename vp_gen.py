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

for fmt in ("ip:port:user:pass", "url"):
    body = {"service_id": 10703, "plan_key": "dc_unlim", "country": "us",
            "protocol": "HTTP", "format": fmt}
    r = requests.post(f"{BASE}/api/customer/proxies/generate", headers=H, json=body, timeout=60)
    print("fmt", fmt, "->", r.status_code)
    txt = r.text
    # mask credentials before printing
    try:
        j = r.json()
        print("  keys:", sorted(j.keys()))
        for k, v in j.items():
            if isinstance(v, list) and v:
                sample = str(v[0])
                masked = sample
                if "@" in sample:
                    u, _, hp = sample.rpartition("@")
                    masked = u[:6] + "***@" + hp
                print(f"  {k}[0]: {masked[:120]}  (n={len(v)})")
            elif not isinstance(v, (list, dict)):
                print(f"  {k}: {v}")
    except Exception:
        print("  raw:", txt[:300])
