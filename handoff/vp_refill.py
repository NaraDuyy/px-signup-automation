"""Keep the datacenter proxy pool healthy and stocked (handover copy).

Credentials come from the environment, never from this file:

    set VP_USER=<pool account>
    set VP_PWD=<pool password>
    python vp_refill.py [target] [life_seconds]

Each run:
  1. tests every line currently in proxy.txt and keeps the ones that still work
  2. tops the pool back up to TARGET with fresh sessions
  3. rewrites proxy.txt atomically

The liveness check deliberately uses a neutral geo endpoint. The Roblox signup
endpoint is PX-gated for every exit, so it can no longer be used as a health
probe -- an earlier version did exactly that and rewrote the pool to zero lines
every cycle while the fleet silently ran proxyless.
"""
import os
import random
import string
import sys
from concurrent.futures import ThreadPoolExecutor

import requests

HOST = os.environ.get("VP_HOST", "na-dc.vaultproxies.com")
PORT = int(os.environ.get("VP_PORT", "10808"))
USER = os.environ.get("VP_USER", "")
PWD = os.environ.get("VP_PWD", "")
TARGET = int(sys.argv[1]) if len(sys.argv) > 1 else 120
LIFE = int(sys.argv[2]) if len(sys.argv) > 2 else 180
HERE = os.path.dirname(os.path.abspath(__file__))
PROXY_FILE = os.path.join(HERE, "proxy.txt")
GEO_URL = "http://ip-api.com/json/?fields=query,country"


def new_line():
    s = "".join(random.choices(string.ascii_lowercase + string.digits, k=8))
    return f"http://{USER}-geo-us-sess-{s}-life-{LIFE}:{PWD}@{HOST}:{PORT}"


def clean(line):
    """True when the exit is alive and geolocates to the US."""
    p = line if "://" in line else "http://" + line
    try:
        s = requests.Session()
        s.trust_env = False      # the host env sets a dead HTTP_PROXY
        r = s.get(GEO_URL, proxies={"http": p, "https": p}, timeout=20)
        return r.json().get("country") == "United States"
    except Exception:
        return False


def main():
    if not USER or not PWD:
        print("refill: VP_USER / VP_PWD not set", flush=True)
        return 2

    existing = []
    if os.environ.get("VP_FORCE") != "1" and os.path.exists(PROXY_FILE):
        with open(PROXY_FILE, encoding="utf-8", errors="replace") as fh:
            existing = [l.strip() for l in fh if l.strip()]

    kept, dropped = [], 0
    if existing:
        with ThreadPoolExecutor(max_workers=16) as ex:
            for line, ok in zip(existing, ex.map(clean, existing)):
                if ok:
                    kept.append(line)
                else:
                    dropped += 1

    added, tries = 0, 0
    while len(kept) < TARGET and tries < TARGET * 4:
        batch = [new_line() for _ in range(min(24, TARGET - len(kept)))]
        tries += len(batch)
        with ThreadPoolExecutor(max_workers=16) as ex:
            for line, ok in zip(batch, ex.map(clean, batch)):
                if ok and len(kept) < TARGET:
                    kept.append(line)
                    added += 1

    tmp = PROXY_FILE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write("\n".join(kept) + ("\n" if kept else ""))
    os.replace(tmp, PROXY_FILE)
    print(f"refill: kept={len(kept) - added} dropped_dead={dropped} "
          f"added={added} total={len(kept)} life={LIFE}s", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
