"""One production cycle for the cron scheduler (no LLM, script-only job).

  signup batch (2 accounts) -> bridge submit (US) -> bridge poll (+getcookie fallback)

Guards against overlap with a pid lock. Prints one compact summary line pair so
the scheduler can deliver it verbatim.
"""

import json
import os
import pathlib
import subprocess
import sys
import time

import psutil

HERE = pathlib.Path(__file__).parent
PY = sys.executable
LOCK = HERE / "cycle.lock"
SIGNUPS_PER_CYCLE = 6      # fallback when the loop stops early
BATCH = 6                  # accounts per batch (>= instances so every worker is busy)
BUDGET_MIN = 25            # keep under the 30m tick so the lock never skips


def pid_alive(pid):
    try:
        p = psutil.Process(pid)
        return p.is_running() and "python" in (p.name() or "").lower()
    except Exception:
        return False


def clean_env(extra=None):
    """Strip inherited Hermes-venv PYTHONPATH/PYTHONHOME: they make cffi resolve
    to the venv copy (2.1.1) against Python313's _cffi_backend (2.0.0), and
    pythonnet dies before creating any runtime."""
    env = {k: v for k, v in os.environ.items()
           if k.upper() not in ("PYTHONPATH", "PYTHONHOME")}
    if extra:
        env.update(extra)
    return env


def run(args, timeout=3600):
    try:
        r = subprocess.run([PY, "-u"] + args, cwd=str(HERE),
                           capture_output=True, text=True, timeout=timeout,
                           env=clean_env())
        return (r.stdout or "") + (r.stderr or "")
    except subprocess.TimeoutExpired:
        return "TIMEOUT"
    except Exception as e:
        return f"ERROR {type(e).__name__}: {e}"


def zerofarm_import():
    """Push new accounts into the ZeroFarm folder (Adopt Me by default)."""
    try:
        out = run(["zerofarm_bridge.py", "--import"])
        tail = [l for l in (out or "").splitlines() if l.startswith("done:") or "new of" in l]
        for line in tail[-2:]:
            print("  zerofarm: " + line, flush=True)
    except Exception as e:
        print(f"  zerofarm import failed: {type(e).__name__}", flush=True)


def pool_topup():
    """Fresh residential sessions: a new `-session-` is a new exit IP, so the pool
    is regenerated instead of decaying like the DC list."""
    try:
        out = run(["nettify_px_pool.py", "--want", "8", "--max-lines", "40",
                   "--out", "proxy.txt"])
        tail = [l for l in (out or "").splitlines() if "wrote" in l or "no mintable" in l]
        print("  pool: " + (tail[-1] if tail else "topup: no summary"), flush=True)
    except Exception as e:
        print(f"  pool topup failed: {type(e).__name__}", flush=True)


def mint_screen():
    """Re-snapshot PX mintability: good IPs decay within the hour."""
    try:
        out = run(["mint_health.py", "--workers", "10"])
        tail = [l for l in (out or "").splitlines() if "mintable:" in l]
        print("  mint: " + (tail[-1] if tail else "no summary"), flush=True)
    except Exception as e:
        print(f"  mint screen failed: {type(e).__name__}", flush=True)


def count_created():
    try:
        return len([l for l in (HERE / "created.txt").read_text(
            encoding="utf-8", errors="replace").splitlines()
            if "_|WARNING:" in l])
    except Exception:
        return -1


def main():
    if LOCK.exists():
        try:
            pid = int(LOCK.read_text().strip())
        except Exception:
            pid = 0
        if pid and pid_alive(pid):
            print(f"cycle skipped: previous cycle still running (pid {pid})")
            return 0
        LOCK.unlink(missing_ok=True)
    LOCK.write_text(str(os.getpid()), encoding="utf-8")
    try:
        # diagnostic: capture the cron environment + a host-import probe
        try:
            with open(HERE / "cron_diag.txt", "w", encoding="utf-8") as f:
                for k in ("PATH", "SYSTEMROOT", "WINDIR", "COMSPEC", "USERPROFILE",
                          "TEMP", "PYTHONNET_RUNTIME", "PYTHONNET_PYDLL",
                          "DOTNET_ROOT", "SESSIONNAME", "PROCESSOR_ARCHITECTURE"):
                    f.write(f"{k}={os.environ.get(k, '<unset>')}\n")
                probe = subprocess.run(
                    [PY, "-c",
                     "import sys;sys.path.insert(0,'.');import webview2_host;"
                     "print('IMPORT OK')"],
                    cwd=str(HERE), capture_output=True, text=True, timeout=120,
                    env=clean_env())
                f.write(f"probe rc={probe.returncode}\n")
                f.write("probe stdout=" + (probe.stdout or "")[-500:] + "\n")
                f.write("probe stderr=" + (probe.stderr or "")[-2000:] + "\n")
        except Exception as e:
            print(f"diag failed: {type(e).__name__}")
        # the pool is owned by proxy_keeper.py (a separate scheduled task): it keeps
        # a standing stock of mintable exits and publishes proxy.txt/proxy_good.txt.
        # Topping up here as well would overwrite that stock mid-cycle.
        before = count_created()
        new = 0
        batch = 0
        out1 = out2 = out3 = ""
        started = time.time()
        # continuous: batches back-to-back until the time budget runs out
        while (time.time() - started) < BUDGET_MIN * 60 and not (HERE / "STOP").exists():
            batch += 1
            out1 = run(["run_signup_batch.py", "--count", str(BATCH), "--attempts", "4",
                        "--instances", os.environ.get("INSTANCES", "3")])
            mid = count_created()
            got = max(0, mid - before - new)
            new += got
            out2 = run(["run_bridge_batch.py", "--submit", "--region",
                        os.environ.get("BYPASS_REGION", "NL")])
            out3 = run(["run_bridge_batch.py", "--poll", "--fallback-getcookie"])
            print(f"  batch {batch}: +{got} (cycle {new})", flush=True)
            if got:
                zerofarm_import()
            if got == 0 and batch >= 2:
                # two empty batches in a row -> something is broken; let the
                # next tick try with a fresh engine rather than hammering
                break
        after = count_created()
        queued = out2.count("queued order")
        st = {}
        try:
            st = json.loads((HERE / "bridge_state.json").read_text())
        except Exception:
            pass
        accounts = st.get("accounts", {})
        done = sum(1 for a in accounts.values() if a.get("status") == "done")
        pending = sum(1 for a in accounts.values()
                      if "queue" in str(a.get("status")))
        dead = sum(1 for a in accounts.values()
                   if str(a.get("status")).startswith("dead"))
        fails = sum(1 for o in (out1, out2, out3) if "Traceback" in o)
        print(f"cycle done: +{new} account(s) created "
              f"({after} total) | farmsync done={done} queued={pending} dead={dead}"
              + (f" | {fails} step traceback(s)" if fails else ""))
        if new == 0:
            tail = (out1 or "").strip().splitlines()[-3:]
            for line in tail:
                print("  signup:", line[:160])
        return 0
    finally:
        LOCK.unlink(missing_ok=True)


if __name__ == "__main__":
    sys.exit(main())
