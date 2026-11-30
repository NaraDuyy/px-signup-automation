"""Ask VaultProxies for a fresh proxy list on the active service (masked output)."""
import json
import pathlib

import requests

key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    line = line.strip()
    if line.startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break
H = {"X-API-Key": key, "Content-Type": "application/json"}

body = {"service_id": 10730, "plan_key": "dc_unlim", "country": "us",
        "protocol": "HTTP", "format": "ip:port:user:pass"}
r = requests.post("https://vaultproxies.net/api/customer/proxies/generate",
                  headers=H, json=body, timeout=60)
print("generate ->", r.status_code)
try:
    j = r.json()
except Exception:
    print("raw:", r.text[:300])
    raise SystemExit
print("keys:", sorted(j.keys()))
for k, v in j.items():
    if isinstance(v, list) and v:
        s = str(v[0])
        if "@" in s:
            u, _, hp = s.rpartition("@")
            s = u[:8] + "***@" + hp
        print("%s (n=%d) sample: %s" % (k, len(v), s[:90]))
        pathlib.Path("proxy_new.txt").write_text(
            "\n".join(str(x) for x in v) + "\n", encoding="utf-8")
    elif not isinstance(v, (list, dict)):
        print("%s: %s" % (k, str(v)[:120]))
