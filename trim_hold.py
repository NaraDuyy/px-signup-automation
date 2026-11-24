"""Trim farmsync_hold.txt down to the accounts actually parked in Farmsync.

farmsync_hold.txt gates the ZeroFarm import. After the receiver folder was
trimmed to CAP accounts, everything deleted there must become importable again,
otherwise those accounts sit in neither panel.

This is a ONE-OFF maintenance script, not a scheduled job. A shell loop once
spawned it ~1,000 times and the bash chain had to be killed by hand, so it now
refuses to run concurrently: a second copy exits immediately.
"""
import json
import os
import pathlib
import time

HERE = pathlib.Path(__file__).resolve().parent
hold = HERE / "farmsync_hold.txt"
keep_file = HERE / "farmsync_keep.json"
lock = HERE / ".trim_hold.lock"

# single instance: stale lock older than 10 minutes is taken over
try:
    if lock.exists() and (time.time() - lock.stat().st_mtime) < 600:
        print("trim_hold already running (lock present) — exiting")
        raise SystemExit(0)
    lock.write_text(str(os.getpid()), encoding="utf-8")
except SystemExit:
    raise
except Exception:
    pass

try:
    if not hold.exists():
        print("no hold file")
        raise SystemExit(0)

    keep = set(json.loads(keep_file.read_text(encoding="utf-8"))) if keep_file.exists() else set()
    before = [l.strip() for l in hold.read_text(encoding="utf-8").splitlines() if l.strip()]
    after = [u for u in before if u in keep]
    hold.write_text("\n".join(after) + ("\n" if after else ""), encoding="utf-8")
    print(f"hold {len(before)} -> {len(after)} (released {len(before) - len(after)})")
finally:
    try:
        lock.unlink()
    except Exception:
        pass
