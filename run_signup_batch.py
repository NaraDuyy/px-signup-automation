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
import json
import pathlib
import re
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


def load_dotenv():
    """Pick up .env (ZeroFarm key/folder) — the cron host does not export it."""
    p = HERE / ".env"
    if not p.exists():
        return
    for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, _, v = line.partition("=")
            os.environ.setdefault(k.strip(), v.strip())


_ZF_FOLDER = [None]


def zerofarm_import_line(line):
    """Push ONE freshly created account into ZeroFarm immediately (no rental fill).

    Importing alone only adds it to the folder — it does not touch the running
    farm, unlike fill which moves accounts onto the rental and restarts a group.
    """
    key = os.environ.get("ZEROFARM_API_KEY", "").strip()
    if not key:
        return
    base = os.environ.get("ZEROFARM_BASE_URL", "https://farm.zeropoint.to/api/v1")
    headers = {"Authorization": "Bearer " + key, "Content-Type": "application/json"}
    try:
        if _ZF_FOLDER[0] is None:
            want = os.environ.get("ZEROFARM_FOLDER", "Adopt Me").strip().lower()
            folders = requests.get(base + "/folders", headers=headers, timeout=30).json().get("folders") or []
            fid = next((f["id"] for f in folders if (f.get("name") or "").strip().lower() == want), None)
            if not fid:
                fid = (requests.post(base + "/folders", headers=headers,
                                     json={"name": os.environ.get("ZEROFARM_FOLDER", "Adopt Me")},
                                     timeout=30).json() or {}).get("id")
            _ZF_FOLDER[0] = fid
        if not _ZF_FOLDER[0]:
            return
        r = requests.post(base + "/accounts/import", headers=headers,
                          json={"folderId": _ZF_FOLDER[0], "text": line}, timeout=30)
        if r.status_code < 400:
            j = r.json()
            print(f"  zerofarm: instant import ok (imported={j.get('imported')} "
                  f"duplicates={j.get('duplicates')})", flush=True)
        else:
            print(f"  zerofarm: instant import -> {r.status_code} {r.text[:80]}", flush=True)
    except Exception as exc:
        print(f"  zerofarm: instant import failed ({type(exc).__name__})", flush=True)


def clean_env(extra=None):
    """Strip inherited Hermes-venv PYTHONPATH/PYTHONHOME (cffi version clash
    breaks pythonnet inside the WebView2 host)."""
    env = {k: v for k, v in os.environ.items()
           if k.upper() not in ("PYTHONPATH", "PYTHONHOME")}
    if extra:
        env.update(extra)
    return env


def kill_worker(host, profile):
    """Kill only this instance's process tree (siblings must keep running)."""
    import psutil
    if host is not None:
        try:
            proc = psutil.Process(host.pid)
            for child in proc.children(recursive=True):
                try:
                    child.kill()
                except Exception:
                    pass
            proc.kill()
        except Exception:
            pass
    key = str(profile).lower()
    for proc in psutil.process_iter(["pid", "cmdline"]):
        cl = " ".join(proc.info["cmdline"] or []).lower()
        if key and key in cl:
            try:
                proc.kill()
            except Exception:
                pass
    time.sleep(1)


def cdp_alive(port=9225):
    try:
        return requests.get(f"http://127.0.0.1:{port}/json/version",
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


def one_account(proxy_cfg, tag, slot=None):
    """Boot a host on the slot's port and drive one account on it."""
    slot = slot or {"port": 9225, "profile": TEMP / f"wv2_sig_{tag}"}
    port, profile = slot["port"], slot["profile"]
    profile.mkdir(parents=True, exist_ok=True)
    proxy_url = proxy_config.url(proxy_cfg)
    host_log = HERE / f"sig_{tag}_p{port}_host.log"
    drv_log = HERE / f"sig_{tag}_p{port}_driver.log"
    host = subprocess.Popen(
        [PY, "-u", "webview2_host.py"], cwd=str(HERE),
        env=clean_env({"WV2_PROFILE": str(profile), "WV2_PORT": str(port),
                       "WV2_PROXY": proxy_url}),
        stdout=open(host_log, "w"),
        stderr=subprocess.STDOUT,
        creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    for _ in range(90):
        time.sleep(1)
        if cdp_alive(port):
            break
    else:
        print(f"  host did not boot on port {port}")
        kill_worker(host, profile)
        return None
    with open(drv_log, "w") as fh:
        subprocess.run([PY, "-u", "wv2_driver.py"], cwd=str(HERE),
                       stdout=fh, stderr=subprocess.STDOUT, timeout=1500,
                       env=clean_env({"WV2_PORT": str(port), "WV2_PROXY": proxy_url}))
    kill_worker(host, profile)
    # remember WHEN it was born: the account must rest before its first login
    text = drv_log.read_text(encoding="utf-8", errors="replace")
    if "ACCOUNT CREATED" in text:
        m = re.search(r"saved (\S+) to created\.txt", text)
        if m:
            with open(HERE / "created_at.jsonl", "a", encoding="utf-8") as fh:
                fh.write(json.dumps({"user": m.group(1), "ts": time.time()}) + "\n")
    # attribute the result from THIS driver log, not the shared created.txt
    if "ACCOUNT CREATED" in text:
        m = re.search(r"saved (\S+) to created\.txt", text)
        if m:
            for line in created_lines():
                if line.startswith(m.group(1) + ":"):
                    return line
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--count", type=int, default=3)
    ap.add_argument("--start-index", type=int, default=0,
                    help="skip the first N proxies (already used)")
    ap.add_argument("--attempts", type=int, default=3,
                    help="per account: try this many proxies before giving up")
    ap.add_argument("--instances", type=int, default=1,
                    help="parallel WebView2 windows (ports 9225..9225+N-1)")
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
    import threading
    from concurrent.futures import ThreadPoolExecutor
    from queue import Queue

    n_inst = max(1, args.instances)
    slots = [{"port": 9225 + i,
              "profile": TEMP / f"wv2_w{i}_{int(time.time())}"} for i in range(n_inst)]
    free_slots = Queue()
    for sl in slots:
        free_slots.put(sl)
    bag = list(pool)
    random.shuffle(bag)
    bag_lock = threading.Lock()
    _tl = threading.local()

    def next_proxy():
        with bag_lock:
            if not bag:
                bag.extend(pool)
                random.shuffle(bag)
            return bag.pop()

    def account_job(i):
        slot = getattr(_tl, "slot", None)
        if slot is None:
            slot = free_slots.get()
            _tl.slot = slot
        line = None
        for attempt in range(1, args.attempts + 1):
            cfg = next_proxy()
            print(f"\n=== SIGNUP {i}/{args.count} attempt {attempt}/{args.attempts}"
                  f" on {cfg['host']}:{cfg['port']} (port {slot['port']}) ===", flush=True)
            line = one_account(cfg, f"{int(time.time())}_{i}_{attempt}", slot)
            if line:
                break
            print("  FAILED (see driver log)", flush=True)
        return line

    with ThreadPoolExecutor(max_workers=n_inst) as ex:
        results = list(ex.map(account_job, range(1, args.count + 1)))
    for line in results:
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
