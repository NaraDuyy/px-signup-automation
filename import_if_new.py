"""Change-gated ZeroFarm import.

The 5-minute sweep called GET /folders + GET /accounts (paginated) on every host
even when no new account existed. Eleven hosts x 12 runs/hour from one public IP
tripped ZeroFarm's protection:

    429 {'code': 'rate_limited', 'message': 'Too many imports this hour'}
    403 {'code': 'blocked',  'message': 'Access from your network is blocked ...'}

So the API is only touched when the local account files actually changed. An
unchanged run costs ZERO requests. fill-idle is further throttled to a much
longer interval because it only matters when an account is sitting idle.

Usage (see imp.bat):
    python import_if_new.py --import-if-new --fill-idle-every 60
"""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
MARKER = HERE / ".import_marker.json"
CREATED = HERE / "created.txt"
BYPASS = HERE / "bypass_result.txt"
PY = sys.executable


def fingerprint():
    """Cheap local signature of the account files — no network."""
    sig = {}
    for p in (CREATED, BYPASS):
        try:
            st = p.stat()
            sig[p.name] = [st.st_size, int(st.st_mtime)]
        except FileNotFoundError:
            sig[p.name] = [0, 0]
    return sig


def load_marker():
    try:
        return json.loads(MARKER.read_text(encoding="utf-8"))
    except Exception:
        return {}


def save_marker(m):
    try:
        MARKER.write_text(json.dumps(m), encoding="utf-8")
    except Exception:
        pass


def run(args):
    r = subprocess.run([PY, "-u"] + args, cwd=str(HERE), capture_output=True, text=True)
    out = (r.stdout or "") + (r.stderr or "")
    tail = [l for l in out.splitlines() if l.strip()][-2:]
    for l in tail:
        print("  " + l.strip(), flush=True)
    return r.returncode, out


def main():
    argv = sys.argv[1:]
    fill_every = 0
    revive_every = 0
    if "--fill-idle-every" in argv:
        i = argv.index("--fill-idle-every")
        try:
            fill_every = int(argv[i + 1])
        except (IndexError, ValueError):
            fill_every = 0
        del argv[i:i + 2]
    if "--revive-every" in argv:
        i = argv.index("--revive-every")
        try:
            revive_every = int(argv[i + 1])
        except (IndexError, ValueError):
            revive_every = 0
        del argv[i:i + 2]

    marker = load_marker()

    # Dead/error accounts: buy a fresh cookie from bonevn (150₫ each, capped)
    # rather than leaving them dead. Throttled, so a tick normally costs nothing.
    if revive_every:
        _last = float(marker.get("revive_ts") or 0)
        if time.time() - _last >= revive_every * 60:
            print("revive stage (bonevn getcookie for dead accounts)", flush=True)
            run(["zerofarm_bridge.py", "--revive", "--revive-limit", "25"])
            marker["revive_ts"] = time.time()
            save_marker(marker)

    if "--import-if-new" in argv:
        # Free replacement for bonevn bypasscookie: 3 API calls per new account
        # through a BR exit. Results land in bypass_result.txt, which
        # zerofarm_bridge.read_created() already prefers over the signup cookie.
        run(["globalize.py", "--limit", os.environ.get("GLOBALIZE_LIMIT", "30")])

    sig = fingerprint()
    changed = marker.get("sig") != sig or marker.get("pending")

    if "--import-if-new" in argv and changed:
        # FarmSync membership first: an account living there must never be
        # imported into ZeroFarm (double login = "same account launched
        # experience from different device", which strands the sender).
        print("farmsync membership refresh", flush=True)
        run(["farmsync_membership.py"])
        # Farmsync is filled FIRST: park accounts in the receiver folder until it
        # holds FARMSYNC_REFILL_CAP, and only the surplus reaches ZeroFarm.
        if os.environ.get("FARMSYNC_REFILL", "1") != "0":
            print("farmsync refill stage", flush=True)
            run(["farmsync_refill.py", "--cap",
                 os.environ.get("FARMSYNC_REFILL_CAP", "100")])
        print("accounts changed -> importing", flush=True)
        # Rest-gated import (NOT --direct): the accounts were just created and
        # globalized; joining within seconds of creation is what triggers
        # "Join failed: Captcha V2 (403)". The gate waits REST2_MIN..REST2_MAX
        # (20-40 min) using bypass_at.jsonl, which globalize.py writes.
        rc, out = run(["zerofarm_bridge.py", "--import", "--no-fill"])
        blocked = ("403" in out and "blocked" in out) or "rate_limited" in out
        if rc == 0 and not blocked:
            marker["sig"] = sig
            marker["pending"] = False
            # Start them immediately: an imported account is `idle` until it is
            # on a rental, and --fill-idle moves only idle accounts by explicit
            # id, so the running group is not restarted (measured 4 moved ->
            # running 25->28; 162 moved -> running 91->248).
            # 2026-11-23 (user OK "yes do it": fewer ZeroFarm account-list reads, the budget goes to imports): default OFF.
            # This fill-idle re-read the whole account list (~6 calls + insights) after EVERY import and kept the 30/h ceiling
            # full.  The Eldorado Uploader sender pipeline's FILL step moves idle signups onto the farm every 20 min (with the
            # native trade config set first).  ZEROFARM_AUTOFILL=1 turns the old behaviour back on.
            if os.environ.get("ZEROFARM_AUTOFILL", "0") != "0":
                run(["zerofarm_bridge.py", "--fill-idle", "--folder", "Adopt Me"])
        else:
            # leave the marker untouched so the next tick retries
            marker["pending"] = True
            print("  import did not settle -> will retry next tick", flush=True)
        save_marker(marker)
    elif "--import-if-new" in argv:
        print("no new accounts (0 requests)", flush=True)

    if fill_every:
        last = float(marker.get("last_fill") or 0)
        if time.time() - last >= fill_every * 60:
            print("fill-idle window elapsed", flush=True)
            run(["zerofarm_bridge.py", "--fill-idle", "--folder", "Adopt Me"])
            marker["last_fill"] = time.time()
            save_marker(marker)


if __name__ == "__main__":
    main()
