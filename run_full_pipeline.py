"""Full pipeline: 3 Roblox signups -> bonevn bypass(US) -> Farmsync import.

Per account (so the cookie is never stale):
  1. health-checked proxy from proxy.txt is set as the active line
  2. fresh WebView2 host boots on it (CDP 9225), driver signs up (OS input)
  3. bonevn bypasscookie with region US mints a fresh global cookie
  4. Farmsync create into the folder's ORIGINAL child; verified

Usage (through the `terminal` tool):
  py -3 -u run_full_pipeline.py --count 3 --region US
"""

import argparse
import concurrent.futures
import json
import os
import pathlib
import subprocess
import sys
import time
import uuid

import requests

import proxy_config
import proxy_health
import bonevn_to_farmsync as bridge

HERE = pathlib.Path(__file__).parent
PY = sys.executable
TEMP = pathlib.Path(r"C:\Users\ADMIN\AppData\Local\Temp")


def kill_all():
    import psutil
    for p in psutil.process_iter(["pid", "cmdline"]):
        cl = " ".join(p.info["cmdline"] or [])
        if ("webview2_host.py" in cl or "wv2_driver.py" in cl):
            try:
                p.kill()
            except Exception:
                pass
    subprocess.run(["cmd", "/c", "taskkill /F /IM msedgewebview2.exe"],
                   capture_output=True)
    time.sleep(2)


def cdp_alive():
    try:
        return requests.get("http://127.0.0.1:9225/json/version", timeout=3).status_code == 200
    except Exception:
        return False


def created_count():
    f = HERE / "created.txt"
    if not f.exists():
        return 0
    return len([l for l in f.read_text(encoding="utf-8").splitlines()
                if "_|WARNING:" in l])


def signup_on(proxy_cfg, tag):
    proxy_config.write_proxy(proxy_cfg)
    kill_all()
    profile = TEMP / f"wv2_batch_{tag}"
    profile.mkdir(parents=True, exist_ok=True)
    env = {"WV2_PROFILE": str(profile)}
    log = HERE / f"batch_{tag}_host.log"
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE),
                            env={**os.environ, **env},
                            stdout=open(log, "w"), stderr=subprocess.STDOUT,
                            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    print(f"  host booting on {proxy_cfg['host']}:{proxy_cfg['port']} ...")
    for _ in range(70):
        time.sleep(1)
        if cdp_alive():
            break
    else:
        print("  HOST DID NOT BOOT (CDP never answered)")
        kill_all()
        return None
    print("  host ready (CDP 200)")
    before = created_count()
    dlog = HERE / f"batch_{tag}_driver.log"
    with open(dlog, "w") as fh:
        subprocess.run([PY, "-u", "wv2_driver.py"], cwd=str(HERE),
                       stdout=fh, stderr=subprocess.STDOUT, timeout=1200)
    after = created_count()
    kill_all()
    if after > before:
        lines = [l for l in (HERE / "created.txt").read_text(encoding="utf-8").splitlines()
                 if ".ROBLOSECURITY=" in l]
        return lines[-1]
    print(f"  signup FAILED — see {dlog.name}")
    return None


def parse_account(line):
    parsed = bridge.parse_account_line(line)
    if not parsed:
        raise ValueError(f"unparseable account line: {line[:40]}")
    return parsed


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--count", type=int, default=3)
    ap.add_argument("--region", default="US")
    ap.add_argument("--fallback-getcookie", action="store_true")
    args = ap.parse_args()

    cfgs = proxy_config.load_all()
    print(f"proxy.txt: {len(cfgs)} lines — health checking ...")
    with concurrent.futures.ThreadPoolExecutor(max_workers=9) as ex:
        health = list(ex.map(proxy_health.check, cfgs))
    alive = [c for c, h in zip(cfgs, health) if h["alive"]]
    print(f"alive: {len(alive)}/{len(cfgs)}")
    if len(alive) < args.count:
        print(f"not enough alive proxies for {args.count} accounts")
        return 2

    results = []
    for i, cfg in enumerate(alive[: args.count], 1):
        print(f"\n=== ACCOUNT {i}/{args.count} on {cfg['host']}:{cfg['port']} ===")
        line = signup_on(cfg, f"{i}")
        if not line:
            results.append({"n": i, "proxy": cfg["host"], "signup": "FAILED"})
            continue
        user, pwd, cookie = parse_account(line)
        print(f"  signed up: {user}")

        # bonevn bypass, region from args
        _, items = bridge.bone_order("bypasscookie",
                                     [f"{user}:{pwd}:{cookie}"],
                                     {"region": args.region})
        fresh = None
        for it in items:
            print(f"  bypass: {it.get('result_type')} billable={it.get('billable')}")
            if it.get("category") == "success":
                fresh = bridge.extract_cookie(it.get("results"))
        if not fresh and args.fallback_getcookie:
            print("  fallback getcookie")
            _, items2 = bridge.bone_order("getcookie", [f"{user}:{pwd}"])
            for it in items2:
                if it.get("category") == "success":
                    fresh = bridge.extract_cookie(it.get("results"))
        if not fresh:
            results.append({"n": i, "proxy": cfg["host"], "signup": user,
                            "bypass": "DEAD", "farmsync": "-"})
            continue
        print(f"  fresh cookie: {bridge.mask(fresh)}")

        folder_id = bridge.resolve_folder("original")
        status, info = bridge.fs_create({"username": user, "password": pwd,
                                         "cookie": fresh}, folder_id)
        print(f"  farmsync: {status} {info[:80]}")
        results.append({"n": i, "proxy": cfg["host"], "signup": user,
                        "bypass": "OK", "farmsync": status})

    print("\n=== SUMMARY ===")
    for r in results:
        print(f"  {r['n']}. proxy={r['proxy']:<16} signup={r.get('signup')} "
              f"bypass={r.get('bypass', '-')} farmsync={r.get('farmsync', '-')}")
    ok = sum(1 for r in results if r.get("farmsync") in ("created", "updated"))
    print(f"\nfull pipeline success: {ok}/{args.count}")
    return 0 if ok == args.count else 1


if __name__ == "__main__":
    sys.exit(main())
