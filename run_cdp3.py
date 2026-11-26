"""Pure-CDP fleet with precise failure classification + timings.

Writes one JSON line per attempt to cdp_attempts.jsonl so the "why is it worse
than OS" question can be answered from data instead of impressions.

    python run_cdp3.py --windows 6 --attempts 4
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

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
TEMP = pathlib.Path(os.environ.get("TEMP", "."))
OUT = HERE / "cdp_attempts.jsonl"

LOCK = threading.Lock()
CREATED = []
ATTEMPTS = []
_proxy_i = itertools.count()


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


def classify(text):
    if "ACCOUNT CREATED" in text:
        return "created"
    if "mint failed after retries" in text:
        return "mint_failed"
    if "CDP DEAD" in text:
        return "cdp_dead"
    if "refusal screen detected: puzzle" in text:
        return "px_puzzle"
    if "refusal screen detected: unknown_error" in text:
        return "refusal_unknown"
    if "did not render" in text:
        return "form_not_rendered"
    if "no answer" in text:
        return "no_answer_submit"
    if "HOST WINDOW NOT FOUND" in text:
        return "host_window"
    if "host did not boot" in text:
        return "host_boot"
    if "ConnectionError" in text or "10061" in text or "Max retries exceeded" in text:
        return "host_gone"
    return "other"


def stage_times(text):
    """Seconds spent in each phase, parsed from the driver's own prints."""
    t = {}
    m = re.search(r"minted in ([\d.]+)s", text)
    if m:
        t["mint_s"] = float(m.group(1))
    if "signup form rendered" in text:
        t["form"] = 1
    if "Add password" in text or "add password" in text:
        t["password"] = 1
    if "final Continue" in text:
        t["submit"] = 1
    return t


def attempt(slot, n, proxy, timeout_s=900):
    port = 9240 + slot
    profile = TEMP / f"wv2_c3s{slot}a{n}_{int(time.time() * 1000) % 10 ** 8}"
    profile.mkdir(parents=True, exist_ok=True)
    seed = str(random.randint(10_000, 99_999_999))
    drv_log = HERE / f"c3_{slot}_a{n}_drv.log"
    m_reg = re.search(r"country-([A-Z]{2})-", proxy)
    reg = m_reg.group(1) if m_reg else "??"
    t0 = time.time()

    host = subprocess.Popen(
        [PY, "-u", "webview2_host.py"], cwd=str(HERE),
        env=clean_env({"WV2_PROFILE": str(profile), "WV2_PORT": str(port),
                       "WV2_PROXY": proxy}),
        stdout=open(HERE / f"c3_{slot}_a{n}_host.log", "w"), stderr=subprocess.STDOUT,
        creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    text = ""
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
    except Exception as e:
        text += f"\nRUNNER {type(e).__name__}: {e}\n"
    finally:
        try:
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
        except Exception:
            pass

    dur = round(time.time() - t0, 1)
    kind = classify(text)
    ok = kind == "created"
    user = ""
    m = re.search(r"saved (\S+) to created\.txt", text)
    if m:
        user = m.group(1)
    rec = {"slot": slot, "n": n, "kind": kind, "ok": ok, "user": user,
           "seed": seed, "exit": reg, "dur_s": dur, **stage_times(text)}
    with LOCK:
        ATTEMPTS.append(rec)
        if ok:
            CREATED.append(user)
        with open(OUT, "a", encoding="utf-8") as f:
            f.write(json.dumps(rec) + "\n")
        print(f"  slot{slot} try{n}: {kind:16s} {dur:6.1f}s exit={reg}"
              + (f" -> {user}" if ok else ""), flush=True)
    return ok


def cleanup_orphans():
    """Kill leftover WebView2 / host processes from an earlier round.

    The round's taskkill only reaps the host it started; msedgewebview2
    children can survive and pile up across rounds until the box is out of
    memory (that is what made the window count exceed the configured 6).
    """
    try:
        subprocess.run(["taskkill", "/F", "/IM", "msedgewebview2.exe"],
                       capture_output=True, timeout=60)
    except Exception:
        pass
    try:
        subprocess.run(["powershell", "-NoProfile", "-Command",
                        "Get-CimInstance Win32_Process | Where-Object { $_.Name -like 'python*' "
                        "-and $_.CommandLine -match 'webview2_host' } | "
                        "ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"],
                       capture_output=True, timeout=60)
    except Exception:
        pass
    time.sleep(2)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--windows", type=int, default=6)
    ap.add_argument("--attempts", type=int, default=4)
    ap.add_argument("--want", type=int, default=99)
    ap.add_argument("--timeout", type=int, default=900)
    args = ap.parse_args()

    pool = proxies()
    if not pool:
        raise SystemExit("proxy.txt is empty")
    cleanup_orphans()
    print(f"pure-cdp fleet: {args.windows} window(s), {args.attempts} attempt(s), {len(pool)} exits",
          flush=True)

    def worker(slot):
        time.sleep(slot * 8)                      # gentle stagger
        for n in range(1, args.attempts + 1):
            with LOCK:
                if len(CREATED) >= args.want:
                    return
                proxy = pool[next(_proxy_i) % len(pool)]
            attempt(slot, n, proxy, args.timeout)

    threads = [threading.Thread(target=worker, args=(s,), daemon=True) for s in range(args.windows)]
    t_start = time.time()
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    total = time.time() - t_start

    print(f"\n=== PURE-CDP RESULT: {len(CREATED)} created / {len(ATTEMPTS)} attempts "
          f"in {total/60:.1f} min ===")
    from collections import Counter
    print("  outcomes:", dict(Counter(a["kind"] for a in ATTEMPTS)))
    print(f"  per window per hour: {len(CREATED) / max(args.windows,1) / max(total/3600, .01):.2f}")


if __name__ == "__main__":
    main()
