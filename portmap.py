"""Inventory of CDP ports: which slots are actually up, and what they show."""
import sys

import requests

lo = int(sys.argv[1]) if len(sys.argv) > 1 else 9240
hi = int(sys.argv[2]) if len(sys.argv) > 2 else 9292
alive = []
dead = []
for port in range(lo, hi):
    try:
        lst = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=1.5).json()
    except Exception:
        dead.append(port)
        continue
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        dead.append(port)
        continue
    u = pages[0].get("url", "")[:60]
    alive.append((port, u))

print(f"alive={len(alive)} dead={len(dead)}")
print("dead ports:", ",".join(str(p) for p in dead))
for port, u in alive:
    print(f"  {port} {u}")
