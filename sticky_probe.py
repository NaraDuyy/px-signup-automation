"""Is the exit sticky inside one attempt, and does the proxy touch TLS/headers?

Both are our infrastructure, not the site's opinion of behaviour:
  - if the line rotates the exit between requests, the page loads from IP A,
    the challenge token is minted there, and the submit leaves from IP B
  - if the proxy terminates TLS or injects headers, the request is not the
    browser's own
Prints no credentials and no host names.
"""
import json
import sys
import time

import requests

lines = []
for raw in open("proxy.txt", errors="ignore"):
    raw = raw.strip()
    if not raw:
        continue
    parts = raw.split(":")
    if "://" in raw and "@" in raw:
        lines.append(raw)
    elif len(parts) >= 4:
        lines.append("http://%s:%s@%s:%s" % (parts[2], parts[3], parts[0], parts[1]))
    elif len(parts) == 2:
        lines.append("http://%s:%s" % (parts[0], parts[1]))
    if len(lines) >= 3:
        break

print("lines tested:", len(lines))

for i, px in enumerate(lines, 1):
    ips = []
    for _ in range(6):
        try:
            r = requests.get("https://api.ipify.org?format=json",
                             proxies={"http": px, "https": px}, timeout=15)
            ips.append(r.json().get("ip", "?"))
        except Exception as e:
            ips.append(type(e).__name__)
        time.sleep(2)
    uniq = len(set(ips))
    print(f"line{i}: distinct_exits={uniq} seq={[x.split('.')[0] + '.x.x.x' for x in ips]}")

# what the far side sees: TLS hash + headers, through line 1 and direct
def peet(px=None, tag="direct"):
    try:
        r = requests.get("https://tls.peet.ws/api/all",
                         proxies={"http": px, "https": px} if px else None,
                         timeout=20)
        d = r.json()
        tls = d.get("tls", {})
        h = d.get("http", {})
        hdrs = d.get("headers", [])
        names = [x.split(":")[0].lower() for x in hdrs]
        extra = [n for n in names if n.startswith("x-") or n in
                 ("via", "forwarded", "x-forwarded-for", "x-real-ip", "proxy-connection")]
        print(f"  {tag}: ja3={tls.get('ja3_hash')} ja4={tls.get('ja4')} "
              f"http2={h.get('http2', {}).get('akamai_fingerprint_hash', '')[:16]} "
              f"extra_headers={extra}")
    except Exception as e:
        print(f"  {tag}: failed {type(e).__name__}")

print("fingerprints:")
peet(None, "direct")
if lines:
    peet(lines[0], "via-line1")
