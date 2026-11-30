"""Pull the proxy lines out of a VaultProxies generation response."""
import pathlib

import requests

key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    line = line.strip()
    if line.startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break
H = {"X-API-Key": key, "Content-Type": "application/json"}
r = requests.post("https://vaultproxies.net/api/customer/proxies/generate",
                  headers=H, json={"service_id": 10730, "plan_key": "dc_unlim",
                                   "country": "us", "protocol": "HTTP",
                                   "format": "ip:port:user:pass"}, timeout=60)
j = r.json()
gen = (j.get("generations") or [{}])[0]
print("generation keys:", sorted(gen.keys()))
for k, v in gen.items():
    if isinstance(v, list):
        print("%s: n=%d" % (k, len(v)))
        if v:
            s = str(v[0])
            if "@" in s:
                u, _, hp = s.rpartition("@")
                s = u[:8] + "***@" + hp
            print("   sample:", s[:90])
            pathlib.Path("proxy_new.txt").write_text(
                "\n".join(str(x) for x in v) + "\n", encoding="utf-8")
            print("   wrote proxy_new.txt")
    elif not isinstance(v, (dict,)):
        print("%s: %s" % (k, str(v)[:100]))
    else:
        print("%s: keys=%s" % (k, sorted(v.keys())))
