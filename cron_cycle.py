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

HERE = pathlib.Path(r"C:\Users\ADMIN\Desktop\roblox-account-checker")
PY = r"C:\Users\ADMIN\AppData\Local\Programs\Python\Python313\python.exe"
LOCK = HERE / "cycle.lock"


def pid_alive(pid):
    try:
        p = psutil.Process(pid)
        return p.is_running() and "python" in (p.name() or "").lower()
    except Exception:
        return False


def run(args, timeout=3600):
    try:
        r = subprocess.run([PY, "-u"] + args, cwd=str(HERE),
                           capture_output=True, text=True, timeout=timeout)
        return (r.stdout or "") + (r.stderr or "")
    except subprocess.TimeoutExpired:
        return "TIMEOUT"
    except Exception as e:
        return f"ERROR {type(e).__name__}: {e}"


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
        before = count_created()
        out1 = run(["run_signup_batch.py", "--count", "2"])
        after = count_created()
        new = max(0, after - before)
        out2 = run(["run_bridge_batch.py", "--submit", "--region", "US"])
        out3 = run(["run_bridge_batch.py", "--poll", "--fallback-getcookie"])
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
