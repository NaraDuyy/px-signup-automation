"""Generate proxy.txt lines for ColdProxies residential (sticky US, 5 min).

Usage:  python cold_refill.py [count] [minutes]

Each line gets its own session id, so every attempt leases a different US exit.
Format matches what the driver already reads:  http://user:pass@host:port
"""
import os
import random
import string
import sys

COUNT = int(sys.argv[1]) if len(sys.argv) > 1 else 300
MINS = sys.argv[2] if len(sys.argv) > 2 else "5"

HERE = os.path.dirname(os.path.abspath(__file__))
cfg = {}
for ln in open(os.path.join(HERE, "coldproxies.env"), encoding="utf-8"):
    ln = ln.strip()
    if "=" in ln and not ln.startswith("#"):
        k, v = ln.split("=", 1)
        cfg[k.strip()] = v.strip()

GW = cfg.get("GATEWAY") or f"gw-{cfg['SERVICE_ID']}.coldproxy.com"
U, P, PORT = cfg["PROXY_USERNAME"], cfg["PROXY_PASSWORD"], cfg.get("PORT", "30000")

lines = []
for _ in range(COUNT):
    sid = "".join(random.choices(string.digits, k=9)).lstrip("0") or "1"
    user = f"{U}-country-us-session-{sid}-time-{MINS}m"
    lines.append(f"http://{user}:{P}@{GW}:{PORT}")

out = os.path.join(HERE, "proxy.txt")
with open(out, "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(lines) + "\n")
print(f"wrote {len(lines)} ColdProxies lines to {out} (sticky {MINS}m, country-us)")
