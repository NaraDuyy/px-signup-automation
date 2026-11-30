"""Check whether the stored Nettify BR lines still exit from Brazil."""
import re
from pathlib import Path

import requests

for name in ("nettify_BR_eu_1_http_sticky120.txt", "br_pool.txt"):
    p = Path(name)
    if not p.exists():
        continue
    lines = [ln.strip() for ln in p.read_text(encoding="utf-8", errors="replace").splitlines()
             if ln.strip() and not ln.startswith("#")]
    print(f"{name}: {len(lines)} line(s)")
    for ln in lines[:3]:
        shown = re.sub(r"//[^@]*@", "//[REDACTED]@", ln)
        try:
            r = requests.get("https://ipinfo.io/json",
                             proxies={"http": ln, "https": ln}, timeout=25)
            j = r.json() if r.ok else {}
            print(f"  {shown[:60]:60s} -> {r.status_code} {j.get('country')} {j.get('city')}")
        except Exception as e:
            print(f"  {shown[:60]:60s} -> {type(e).__name__}: {str(e)[:60]}")
