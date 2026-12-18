"""claim_flush.py — drop every claim owned by no live worker (run ONLY while the workers are stopped).

Killing the 20 workers during a planned restart leaves their in-flight claims behind.
Keep a claim only when its state record is already final (joined_world / auth_fail) — history.
Everything else is removed so the fresh workers can pick those accounts up immediately.
"""
import json
import os

STATE = r"C:\px-signup\autojoin_state.json"
CLAIMS = r"C:\px-signup\claims"
DONE = {"joined_world", "auth_fail"}


def main():
    with open(STATE, encoding="utf-8") as fh:
        st = json.load(fh)
    rm = kept = 0
    for fn in os.listdir(CLAIMS):
        if not fn.endswith(".claim"):
            continue
        v = st.get(fn[:-6])
        if v and v.get("final") in DONE:
            kept += 1
            continue
        try:
            os.remove(os.path.join(CLAIMS, fn))
            rm += 1
        except OSError:
            pass
    print("flushed %d kept_done %d" % (rm, kept))


if __name__ == "__main__":
    main()
