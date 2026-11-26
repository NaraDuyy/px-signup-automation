"""Run N signups concurrently with NO OS input: every window drives the page
through CDP, and each window gets its own proxy exit + fingerprint.

    python run_multi.py --count 4 --concurrency 4

Each slot: distinct WebView2 profile, distinct port, distinct proxy line from
proxy.txt, distinct STEALTH_SEED (UA / platform / viewport / timezone / locale /
canvas+WebGL noise).
"""
import argparse
import os
import pathlib
import random
import re
import subprocess
import sys
import threading
import time

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
TEMP = pathlib.Path(os.environ.get("TEMP", "."))

LOCK = threading.Lock()
RESULTS = []


def proxies():
    p = HERE / "proxy.txt"
    rows = [l.strip() for l in p.read_text(encoding="utf-8", errors="replace").splitlines() if l.strip()] if p.exists() else []
    br = [r for r in rows if re.search(r"country-BR-", r)]
    return br or rows


def cdp_alive(port):
    import requests
    try:
        return requests.get(f"http://127.0.0.1:{port}/json/list", timeout=2).status_code == 200
    except Exception:
        return False


def clean_env(extra):
    drop = {k for k in os.environ if k.startswith(("WV2_", "STEALTH_"))}
    env = {k: v for k, v in os.environ.items() if k not in drop}
    env.update(extra)
    env["PYTHONNET_RUNTIME"] = "netfx"
    return env


def one(slot, proxy, timeout_s=900):
    port = 9240 + slot
    profile = TEMP / f"wv2_st{slot}_{int(time.time())}"
    profile.mkdir(parents=True, exist_ok=True)
    seed = str(random.randint(1000, 10_000_000))
    host_log = HERE / f"st_{slot}_host.log"
    drv_log = HERE / f"st_{slot}_drv.log"

    host = subprocess.Popen(
        [PY, "-u", "webview2_host.py"], cwd=str(HERE),
        env=clean_env({"WV2_PROFILE": str(profile), "WV2_PORT": str(port),
                       "WV2_PROXY": proxy}),
        stdout=open(host_log, "w"), stderr=subprocess.STDOUT,
        creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    ok = False
    try:
        for _ in range(90):
            time.sleep(1)
            if cdp_alive(port):
                break
        else:
            raise RuntimeError("host did not boot")
        with open(drv_log, "w") as fh:
            subprocess.run([PY, "-u", "stealth_driver.py"], cwd=str(HERE),
                           stdout=fh, stderr=subprocess.STDOUT, timeout=timeout_s,
                           env=clean_env({"WV2_PORT": str(port), "WV2_PROXY": proxy,
                                          "STEALTH_CDP": "1", "STEALTH_SEED": seed}))
        text = drv_log.read_text(encoding="utf-8", errors="replace")
        ok = "ACCOUNT CREATED" in text
        m = re.search(r"saved (\S+) to created\.txt", text)
        user = m.group(1) if m else ""
    except Exception as e:
        user = ""
        with open(drv_log, "a") as fh:
            fh.write(f"\nRUNNER ERROR {type(e).__name__}: {e}\n")
    finally:
        try:
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)],
                           capture_output=True)
        except Exception:
            pass
    with LOCK:
        RESULTS.append((slot, ok, user, seed))
        print(f"  slot {slot}: {'CREATED ' + user if ok else 'no account'} (seed {seed})", flush=True)
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--count", type=int, default=4)
    ap.add_argument("--concurrency", type=int, default=4)
    ap.add_argument("--timeout", type=int, default=900)
    args = ap.parse_args()

    pool = proxies()
    if not pool:
        raise SystemExit("proxy.txt is empty")
    print(f"stealth fleet: {args.count} account(s), {args.concurrency} window(s) at once, {len(pool)} exits")

    pending = list(range(args.count))
    threads = []

    def worker():
        while True:
            with LOCK:
                if not pending:
                    return
                slot = pending.pop(0)
                proxy = pool[slot % len(pool)]
            one(slot, proxy, args.timeout)

    for _ in range(min(args.concurrency, args.count)):
        t = threading.Thread(target=worker, daemon=True)
        t.start()
        threads.append(t)
    for t in threads:
        t.join()

    created = [r for r in RESULTS if r[1]]
    print(f"\n=== STEALTH SUMMARY: {len(created)}/{args.count} created ===")
    for slot, ok, user, seed in sorted(RESULTS):
        print(f"  slot {slot}: {'OK ' + user if ok else 'fail'} seed={seed}")


if __name__ == "__main__":
    main()
