"""Fetch the signup page through the proxy, then time every head subresource."""
import os
import re
import time
from urllib.parse import urljoin, urlparse

import requests

base = os.path.dirname(os.path.abspath(__file__))
rows = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]
line = next(r for r in rows if "coldproxy" in r)
URL = "https://www.roblox.com/createaccount"
P = {"http": line, "https": line}
UA = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36"}

html = requests.get(URL, proxies=P, headers=UA, timeout=45).text
head = html.split("</head>")[0]
refs = re.findall(r'<(?:script|link)[^>]*(?:src|href)="([^"]+)"', head)
print(f"head_refs={len(refs)}")

seen = set()
for r in refs[:14]:
    u = urljoin(URL, r)
    h = urlparse(u).netloc
    tag = "inline" if u.startswith("data:") else h
    if tag in seen or u.startswith("data:"):
        continue
    seen.add(tag)
    t0 = time.time()
    try:
        rr = requests.get(u, proxies=P, headers=UA, timeout=20, stream=True)
        rr.close()
        print(f"  {rr.status_code} {time.time()-t0:5.1f}s {len(rr.content) if not rr.is_redirect else 0:>7}B {u[:78]}")
    except Exception as e:
        print(f"  ERR {time.time()-t0:5.1f}s {type(e).__name__} {u[:78]}")
