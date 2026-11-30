"""Can dc_unlim actually exit from Brazil via the documented country parameter?

Generates a line with country=br and immediately tests its real exit country.
"""
import pathlib
import re

import requests

BASE = "https://vaultproxies.net"
key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    line = line.strip()
    if line.startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break
if not key:
    raise SystemExit("no KEY= in vaultproxies_key.txt")
H = {"X-API-Key": key, "Content-Type": "application/json"}

for svc in (10730, 10703):
    for country in ("br", "us"):
        body = {"service_id": svc, "plan_key": "dc_unlim", "country": country,
                "protocol": "HTTP", "format": "ip:port:user:pass"}
        r = requests.post(f"{BASE}/api/customer/proxies/generate", headers=H,
                          json=body, timeout=60)
        if r.status_code != 200:
            print(f"svc={svc} country={country}: HTTP {r.status_code} {r.text[:90]}")
            continue
        data = r.json()
        lines = data.get("proxies") or data.get("lines") or data.get("data") or []
        if isinstance(lines, dict):
            lines = lines.get("proxies") or []
        if not lines:
            print(f"svc={svc} country={country}: 200 but no lines; keys={sorted(data.keys())}")
            continue
        ln = lines[0] if isinstance(lines[0], str) else str(lines[0])
        shown = re.sub(r"//[^@]*@", "//[REDACTED]@", ln)
        host, port, user, pwd = (ln.split(":") + ["", "", "", ""])[:4] if "://" not in ln else ("", "", "", "")
        url = ln if "://" in ln else f"http://{user}:{pwd}@{host}:{port}"
        try:
            probe = requests.get("https://ipinfo.io/json",
                                 proxies={"http": url, "https": url}, timeout=30)
            j = probe.json()
            print(f"svc={svc} country={country}: line={shown[:52]:52s} -> "
                  f"{j.get('country')} {j.get('city')} {str(j.get('org'))[:40]}")
        except Exception as e:
            print(f"svc={svc} country={country}: line={shown[:52]} probe failed {type(e).__name__}")
