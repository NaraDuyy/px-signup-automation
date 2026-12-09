"""Generate a fresh datacenter line pool for the active service."""
import pathlib

import requests

SID = 11213
key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    if line.strip().startswith("KEY="):
        key = line.strip().split("=", 1)[1].strip()
        break
H = {"X-API-Key": key, "Content-Type": "application/json"}

svc = requests.get(f"https://vaultproxies.net/api/customer/services/{SID}",
                   headers=H, timeout=30)
print("detail GET ->", svc.status_code)
if svc.ok:
    j = svc.json()
    s = j.get("service") or j
    cred = s.get("credentials") or {}
    print("  keys:", sorted(s.keys()))
    for k in ("id", "status", "category_key", "expires_at", "created_at", "bandwidth_used_mb"):
        if k in s:
            print(f"  {k}: {s[k]}")
    for k, v in cred.items():
        v = str(v)
        if k.lower() in ("password", "username"):
            v = v[:6] + "***"
        print(f"  cred.{k}: {v[:70]}")

r = requests.post("https://vaultproxies.net/api/customer/proxies/generate", headers=H,
                  json={"service_id": SID, "plan_key": "dc_unlim", "country": "us",
                        "protocol": "HTTP", "format": "ip:port:user:pass"}, timeout=90)
print("generate ->", r.status_code)
try:
    j = r.json()
except Exception:
    print(r.text[:300])
    raise SystemExit

gen = (j.get("generations") or [{}])[0]
for k, v in gen.items():
    if isinstance(v, list):
        print(f"  {k}: n={len(v)}")
        pathlib.Path("proxy_new.txt").write_text("\n".join(str(x) for x in v) + "\n",
                                                 encoding="utf-8")
        print("  wrote proxy_new.txt")
    elif not isinstance(v, dict):
        print(f"  {k}: {str(v)[:80]}")
    else:
        print(f"  {k}: keys={sorted(v.keys())}")
if "error" in j:
    print("ERROR:", j["error"])
