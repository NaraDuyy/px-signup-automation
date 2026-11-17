"""Health-check every proxy in proxy.txt (parallel).

A proxy is ALIVE when it returns HTTP 200 on Roblox's createaccount page within
the timeout; geo info comes from ip-api through the same exit.

Usage (through the `terminal` tool):
  py -3 -u proxy_health.py            # table for all lines
  py -3 -u proxy_health.py --json     # machine-readable
"""

import argparse
import concurrent.futures
import json
import sys

import requests

import proxy_config


def check(cfg, timeout=15):
    url = (f"http://{cfg['user']}:{cfg['password']}@{cfg['host']}:{cfg['port']}"
           if cfg["user"] else f"http://{cfg['host']}:{cfg['port']}")
    proxies = {"http": url, "https": url}
    out = {"proxy": f"{cfg['host']}:{cfg['port']}", "alive": False,
           "roblox": None, "ip": None, "country": None, "isp": None,
           "latency": None}
    try:
        import time
        t0 = time.time()
        r = requests.get("https://www.roblox.com/createaccount",
                         proxies=proxies, timeout=timeout)
        out["latency"] = round(time.time() - t0, 2)
        out["roblox"] = r.status_code
        out["alive"] = r.status_code == 200
    except Exception as e:
        out["roblox"] = f"ERR {type(e).__name__}"
        return out
    try:
        g = requests.get("http://ip-api.com/json/?fields=status,country,countryCode,isp,query",
                         proxies=proxies, timeout=timeout).json()
        out["ip"] = g.get("query")
        out["country"] = f"{g.get('countryCode')} {g.get('country', '')}".strip()
        out["isp"] = g.get("isp")
    except Exception:
        pass
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--timeout", type=int, default=15)
    args = ap.parse_args()

    cfgs = proxy_config.load_all()
    if not cfgs:
        print("no proxies in proxy.txt")
        return 1
    with concurrent.futures.ThreadPoolExecutor(max_workers=min(9, len(cfgs))) as ex:
        results = list(ex.map(lambda c: check(c, args.timeout), cfgs))

    if args.json:
        print(json.dumps(results, indent=1))
        return 0
    alive = [r for r in results if r["alive"]]
    print(f"{'#':<2} {'proxy':<24} {'status':<10} {'geo':<18} {'lat':<6}")
    for i, r in enumerate(results):
        print(f"{i:<2} {r['proxy']:<24} {str(r['roblox']):<10} "
              f"{str(r['country']):<18} {str(r['latency']):<6}")
    print(f"\nalive: {len(alive)}/{len(results)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
