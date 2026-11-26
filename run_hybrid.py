"""Hybrid fleet: many windows, typing on CDP, every click on one serialized OS
broker (clickd).  Windows are staggered so the click stream stays busy without
becoming the bottleneck.

    python run_hybrid.py --windows 9 --want 5 --attempts 5 --stagger 25

Prints clickd utilisation at the end (target ~0.6-0.8).
"""
import argparse
import itertools
import json
import os
import pathlib
import random
import re
import subprocess
import sys
import threading
import time
import urllib.request

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
TEMP = pathlib.Path(os.environ.get("TEMP", "."))
CLICKD = "http://127.0.0.1:9310"

LOCK = threading.Lock()
CREATED = []
ATTEMPTS = []
_proxy_i = itertools.count()


def http_json(url, data=None, timeout=60):
    req = urllib.request.Request(url, data=(json.dumps(data).encode() if data else None),
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read() or b"{}")


def ensure_clickd():
    try:
        http_json(CLICKD + "/ping", timeout=3)
        print("clickd already running", flush=True)
        return None
    except Exception:
        pass
    p = subprocess.Popen([PY, "-u", "clickd.py", "--port", "9310"], cwd=str(HERE),
                         stdout=open(HERE / "clickd.log", "a"), stderr=subprocess.STDOUT,
                         creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    for _ in range(30):
        time.sleep(1)
        try:
            http_json(CLICKD + "/ping", timeout=2)
            print("clickd started", flush=True)
            return p
        except Exception:
            continue
    raise SystemExit("clickd did not start")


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
    drop = {k for k in os.environ if k.startswith(("WV2_", "STEALTH_", "CLICKD_"))}
    env = {k: v for k, v in os.environ.items() if k not in drop}
    env.update(extra)
    env["PYTHONNET_RUNTIME"] = "netfx"
    return env


def attempt(slot, n, proxy, timeout_s=900):
    port = 9240 + slot
    profile = TEMP / f"wv2_hy{slot}a{n}_{int(time.time() * 1000) % 10 ** 8}"
    profile.mkdir(parents=True, exist_ok=True)
    seed = str(random.randint(10_000, 99_999_999))
    drv_log = HERE / f"hy_{slot}_a{n}_drv.log"
    m_reg = re.search(r"country-([A-Z]{2})-", proxy)
    reg = m_reg.group(1) if m_reg else "??"

    host = subprocess.Popen(
        [PY, "-u", "webview2_host.py"], cwd=str(HERE),
        env=clean_env({"WV2_PROFILE": str(profile), "WV2_PORT": str(port),
                       "WV2_PROXY": proxy}),
        stdout=open(HERE / f"hy_{slot}_a{n}_host.log", "w"), stderr=subprocess.STDOUT,
        creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    ok, user, note = False, "", ""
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
                                          "STEALTH_CDP": "1", "STEALTH_SEED": seed,
                                          "CLICKD_URL": CLICKD}))
        text = drv_log.read_text(encoding="utf-8", errors="replace")
        ok = "ACCOUNT CREATED" in text
        m = re.search(r"saved (\S+) to created\.txt", text)
        user = m.group(1) if m else ""
        if not ok:
            r = re.search(r"refusal screen detected: (\S+)", text)
            note = r.group(1) if r else ("no-answer" if "no answer" in text else "other")
    except Exception as e:
        note = f"runner:{type(e).__name__}"
    finally:
        try:
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
        except Exception:
            pass
    with LOCK:
        ATTEMPTS.append({"slot": slot, "n": n, "ok": ok, "user": user, "exit": reg, "note": note})
        if ok:
            CREATED.append(user)
        print(f"  slot{slot} try{n}: {'CREATED ' + user if ok else 'fail ' + note} (exit {reg})",
              flush=True)
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--windows", type=int, default=9)
    ap.add_argument("--want", type=int, default=5)
    ap.add_argument("--attempts", type=int, default=5)
    ap.add_argument("--stagger", type=float, default=25.0)
    ap.add_argument("--timeout", type=int, default=900)
    args = ap.parse_args()

    pool = proxies()
    if not pool:
        raise SystemExit("proxy.txt is empty")
    ensure_clickd()
    print(f"hybrid fleet: {args.windows} window(s), want {args.want}, "
          f"{args.attempts} attempt(s), stagger {args.stagger:.0f}s, {len(pool)} exits", flush=True)

    def worker(slot):
        time.sleep(slot * args.stagger)          # spread the submit phases
        for n in range(1, args.attempts + 1):
            with LOCK:
                if len(CREATED) >= args.want:
                    return
                proxy = pool[next(_proxy_i) % len(pool)]
            attempt(slot, n, proxy, args.timeout)
            if len(CREATED) >= args.want:
                return

    threads = [threading.Thread(target=worker, args=(s,), daemon=True) for s in range(args.windows)]
    for t in threads:
        t.start()
    for t in threads:
        t.join()

    try:
        stats = http_json(CLICKD + "/stats", timeout=10)
    except Exception:
        stats = {}
    print(f"\n=== HYBRID RESULT: {len(CREATED)}/{args.want} created from {len(ATTEMPTS)} attempt(s) ===")
    print(f"    clickd: clicks={stats.get('clicks')} util={stats.get('util')} "
          f"errors={stats.get('errors')} elapsed={stats.get('elapsed_s')}s")
    for a in sorted(ATTEMPTS, key=lambda x: (x["slot"], x["n"])):
        print(f"  slot{a['slot']} try{a['n']}: {'OK ' + a['user'] if a['ok'] else 'fail ' + a['note']}")


if __name__ == "__main__":
    main()
