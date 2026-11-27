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
BATCH = 3                  # = instances: 3 accounts per batch
# Continuous operation: the cycle no longer stops early to dodge the next tick.
# px-cycle now fires every 5 min purely as a SUPERVISOR — the pid lock makes a
# second start exit immediately, so a finished/crashed cycle is restarted
# within minutes while a running one is never doubled up. One batch used to eat
# the whole 25-min budget, leaving the host idle ~10 min per tick.
BUDGET_MIN = int(os.environ.get("CYCLE_BUDGET_MIN", "240"))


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
        out = run(["import_if_new.py", "--import-if-new"])  # change-gated: 0 API calls when nothing new
        tail = [l for l in (out or "").splitlines() if l.startswith("done:") or "new of" in l]
        for line in tail[-2:]:
            print("  zerofarm: " + line, flush=True)
    except Exception as e:
        print(f"  zerofarm import failed: {type(e).__name__}", flush=True)


def ensure_pool(min_lines=6, want=12, max_new=12):
    """A batch needs ~4 exits per account attempt; with 3 workers the 20-min
    keeper timer alone starves the cycle (measured: 1-5 exits -> 1 worker,
    +3 accounts in 20 min). Top up on demand instead of waiting for the timer.
    """
    try:
        pool = HERE / "proxy.txt"
        n = len([l for l in pool.read_text(encoding="utf-8").splitlines() if l.strip()]) if pool.exists() else 0
        if n >= min_lines:
            return n
        print(f"  pool low ({n} exits) -> keeper top-up", flush=True)
        out = run(["proxy_keeper.py", "--want", str(want), "--max-new", str(max_new), "--ttl", "120", "--budget-s", "300"])
        tail = [l for l in (out or "").splitlines() if "stock now" in l]
        print("  pool: " + (tail[-1].strip() if tail else "topup: no summary"), flush=True)
    except Exception as e:
        print(f"  pool topup failed: {type(e).__name__}", flush=True)
    return 0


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
        # orphan sweep: a killed cycle can leave Edge running with no host, and
        # those orphans block the next host from booting cleanly.
        # BUT this kills EVERY msedgewebview2 on the box, so while the CDP fleet
        # is running it murders all live windows at once (measured: 1,671 of
        # 1,778 cdp_dead events landed in clusters of >=3 within 10 s, many of
        # exactly 10 -- the fleet's whole window count). Only sweep when the
        # fleet is not up.
        try:
            _q = subprocess.run(
                ["powershell", "-NoProfile", "-Command",
                 "Get-CimInstance Win32_Process | Where-Object { "
                 "$_.CommandLine -match 'run_cdp_live' } | Measure-Object | "
                 "Select-Object -ExpandProperty Count"],
                capture_output=True, text=True, timeout=30)
            _fleet = int((_q.stdout or "0").strip() or 0)
        except Exception:
            _fleet = 0
        if _fleet:
            print(f"orphan sweep skipped: CDP fleet is running ({_fleet} runner)")
        else:
            try:
                subprocess.run(["cmd", "/c", "taskkill /F /IM msedgewebview2.exe"],
                               capture_output=True, timeout=60)
            except Exception:
                pass
        ensure_pool()
        before = count_created()
        new = 0
        batch = 0
        out1 = out2 = out3 = ""
        started = time.time()
        # continuous: batches back-to-back until the time budget runs out
        while (time.time() - started) < BUDGET_MIN * 60 and not (HERE / "STOP").exists():
            batch += 1
            out1 = run(["run_signup_batch.py", "--count", str(BATCH), "--attempts", "2",
                        "--instances", os.environ.get("INSTANCES", "3")])
            mid = count_created()
            got = max(0, mid - before - new)
            new += got
            # NL globalize: a cookie created outside NL is dead when the farm
            # joins from NL, so the account must log in once from NL first.
            # Enable with BYPASS_ENABLE=1, disable for region-matched direct.
            if os.environ.get("BYPASS_ENABLE", "1") != "0":
                out2 = run(["run_bridge_batch.py", "--submit", "--region",
                            os.environ.get("BYPASS_REGION", "NL")])
                out3 = run(["run_bridge_batch.py", "--poll", "--fallback-getcookie"])
            else:
                out2 = out3 = ""
            print(f"  batch {batch}: +{got} (cycle {new})", flush=True)
            zerofarm_import()   # direct import: also retries anything missed
            if got == 0 and batch >= 2:
                # two empty batches in a row -> something is broken; let the
                # next tick try with a fresh engine rather than hammering
                break
        zerofarm_import()   # catch anything the last batch created
        after = count_created()
        fails = sum(1 for o in (out1,) if "Traceback" in o)
        print(f"cycle done: +{new} account(s) created ({after} total) | "
              f"direct import to ZeroFarm"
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
