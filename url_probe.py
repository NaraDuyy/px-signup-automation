"""Fetch the signup URL through one line of each provider; report status + timing."""
import os
import re
import time

import requests

base = os.path.dirname(os.path.abspath(__file__))
rows = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]
URL = "https://www.roblox.com/createaccount"
HDR = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36"}

for tag, key in (("coldproxy", "coldproxy"), ("vaultproxies", "vaultproxies")):
    line = next((r for r in rows if key in r), None)
    if not line:
        print(f"{tag}: no line")
        continue
    host = re.search(r"@([^:/@]+)", line).group(1)
    t0 = time.time()
    try:
        r = requests.get(URL, proxies={"http": line, "https": line}, headers=HDR, timeout=45, allow_redirects=False)
        dt = time.time() - t0
        body = r.text or ""
        marker = ""
        for m in ("createaccount", "Roblox", "px-captcha", "challenge", "_px"):
            if m.lower() in body.lower():
                marker += m + ","
        print(f"{tag}: host={host} status={r.status_code} {dt:.1f}s bytes={len(body)} seen={marker}")
    except Exception as e:
        dt = time.time() - t0
        print(f"{tag}: host={host} ERR {type(e).__name__}: {str(e)[:70]} after {dt:.1f}s")
