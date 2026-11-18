"""SIGNUP pipeline only — keeps producing accounts, never waits on bonevn.

For each account: health-checked proxy from proxy.txt (rotating), fresh
WebView2 host + OS-input driver, append the account to created.txt, move on.

Usage (through the `terminal` tool):
  py -3 -u run_signup_batch.py --count 3
  py -3 -u run_signup_batch.py --count 10 --start-index 3
"""

import argparse
import concurrent.futures
import os
import pathlib
import subprocess
import sys
import tempfile
import time

import requests

import proxy_config
import proxy_health

HERE = pathlib.Path(__file__).parent
PY = sys.executable
TEMP = pathlib.Path(os.environ.get("TEMP") or tempfile.gettempdir())


def clean_env(extra=None):
    """Strip inherited Hermes-venv PYTHONPATH/PYTHONHOME (cffi version clash
    breaks pythonnet inside the WebView2 host)."""
    env = {k: v for k, v in os.environ.items()
           if k.upper() not in ("PYTHONPATH", "PYTHONHOME")}
    if extra:
        env.update(extra)
    return env


def kill_all():
    import psutil
    for p in psutil.process_iter(["pid", "cmdline"]):
        cl = " ".join(p.info["cmdline"] or [])
        if "webview2_host.py" in cl or "wv2_driver.py" in cl:
            try:
                p.kill()
            except Exception:
                pass
    subprocess.run(["cmd", "/c", "taskkill /F /IM msedgewebview2.exe"],
                   capture_output=True)
    time.sleep(2)


def cdp_alive():
    try:
        return requests.get("http://127.0.0.1:9225/json/version",
                            timeout=3).status_code == 200
    except Exception:
        return False


def ident(cfg):
    """Proxy identity: Nettify sessions share host:port and differ by user."""
    return f"{cfg.get('user', '')}@{cfg['host']}:{cfg['port']}"


def created_lines():
    f = HERE / "created.txt"
    if not f.exists():
        return []
    return [l for l in f.read_text(encoding="utf-8").splitlines()
            if "_|WARNING:" in l]


def one_account(proxy_cfg, tag):
    proxy_config.write_proxy(proxy_cfg)
    kill_all()
    profile = TEMP / f"wv2_sig_{tag}"
    profile.mkdir(parents=True, exist_ok=True)
    host = subprocess.Popen(
        [PY, "-u", "webview2_host.py"], cwd=str(HERE),
        env=clean_env({"WV2_PROFILE": str(profile)}),
        stdout=open(HERE / f"sig_{tag}_host.log", "w"),
        stderr=subprocess.STDOUT,
        creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    for _ in range(70):
        time.sleep(1)
        if cdp_alive():
            break
    else:
        print("  host did not boot")
        kill_all()
        return None
    before = len(created_lines())
    with open(HERE / f"sig_{tag}_driver.log", "w") as fh:
        subprocess.run([PY, "-u", "wv2_driver.py"], cwd=str(HERE),
                       stdout=fh, stderr=subprocess.STDOUT, timeout=1200,
                       env=clean_env())
    after = len(created_lines())
    kill_all()
    if after > before:
        return created_lines()[-1]
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--count", type=int, default=3)
    ap.add_argument("--start-index", type=int, default=0,
                    help="skip the first N proxies (already used)")
    ap.add_argument("--attempts", type=int, default=3,
                    help="per account: try this many proxies before giving up")
    args = ap.parse_args()

    cfgs = proxy_config.load_all()
    print(f"proxy.txt: {len(cfgs)} lines — health checking ...")
    with concurrent.futures.ThreadPoolExecutor(max_workers=9) as ex:
        health = list(ex.map(proxy_health.check, cfgs))
    alive = [c for c, h in zip(cfgs, health) if h["alive"]]
    print(f"alive: {len(alive)}/{len(cfgs)}")

    good_file = HERE / "proxy_good.txt"
    good = set()
    if good_file.exists():
        good = {l.strip() for l in
                good_file.read_text(encoding="utf-8").splitlines() if l.strip()}
    if good:
        pool = [c for c in alive if ident(c) in good]
        print(f"mintable pool: {len(pool)} (from proxy_good.txt)")
        if not pool:
            print("proxy_good.txt is stale — re-screening the pool ...")
            subprocess.run([PY, "-u", "mint_health.py"], cwd=str(HERE), env=clean_env())
            good = {l.strip() for l in
                    good_file.read_text(encoding="utf-8").splitlines() if l.strip()}
            pool = [c for c in alive if ident(c) in good]
    else:
        pool = alive
    pool = pool[args.start_index:] or pool
    if not pool:
        print("no usable proxies")
        return 2

    made, tried = [], 0
    import random
    bag = list(pool)
    random.shuffle(bag)
    for i in range(1, args.count + 1):
        line = None
        for attempt in range(1, args.attempts + 1):
            if not bag:
                bag = list(pool)
                random.shuffle(bag)
            cfg = bag.pop()
            tried += 1
            print(f"\n=== SIGNUP {i}/{args.count} attempt {attempt}/{args.attempts}"
                  f" on {cfg['host']}:{cfg['port']} ===")
            line = one_account(cfg, f"{int(time.time())}_{i}_{attempt}")
            if line:
                break
            print("  FAILED (see sig_*_driver.log)")
        if line:
            user = line.split(":", 1)[0]
            made.append(user)
            print(f"  created: {user}")
    print(f"\n=== SIGNUP SUMMARY: {len(made)}/{args.count} created ===")
    for u in made:
        print(" ", u)
    print("next: py -3 -u run_bridge_batch.py --submit   (bonevn+farmsync, non-blocking)")
    return 0 if made else 1


if __name__ == "__main__":
    sys.exit(main())
