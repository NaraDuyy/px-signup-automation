"""Remove stale .claim files for accounts that are eligible for a retry.

A worker only deletes its claim after it writes the record. If the worker
dies / errors in between, the claim file survives forever and try_claim()
blocks every worker from picking that account up again -> the whole fleet
goes idle even though retry-eligible accounts are waiting.

Rule: claim mtime older than 20 min AND state record says final in
(gate_fail, no_play_dialog, login_fail) AND tries < 3  -> safe to unclaim.
Claims for accounts that are not in the state yet (in-flight) are left alone.
"""
import json
import os
import time

STATE = r"C:\px-signup\autojoin_state.json"
CLAIMS = r"C:\px-signup\claims"
RETRY = {"gate_fail", "no_play_dialog", "login_fail"}
MAX_TRIES = 3
STALE = 2700  # 45 min — must be longer than the slowest real solve (6-hold gate_fail ~14-20 min)


def main():
    with open(STATE, encoding="utf-8") as fh:
        st = json.load(fh)
    now = time.time()
    removed = 0
    kept = 0
    for fn in os.listdir(CLAIMS):
        if not fn.endswith(".claim"):
            continue
        nm = fn[:-6]
        v = st.get(nm)
        if not v:
            continue  # in-flight, nobody else may touch it
        if v.get("final") in RETRY and v.get("tries", 1) < MAX_TRIES:
            p = os.path.join(CLAIMS, fn)
            try:
                age = now - os.path.getmtime(p)
            except OSError:
                continue
            if age > STALE:
                try:
                    os.remove(p)
                    removed += 1
                except OSError:
                    pass
            else:
                kept += 1
    print("removed %d kept_fresh %d" % (removed, kept))


if __name__ == "__main__":
    main()
