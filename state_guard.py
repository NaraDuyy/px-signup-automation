"""Detect a zero-filled / corrupt autojoin_state.json and rebuild it from autojoin_results.jsonl.

2026-12-19: a host hard reset mid-write zero-filled autojoin_state.json (403,792 NUL bytes);
every worker died at startup with RuntimeError: state unreadable: JSONDecodeError while heal20
kept respawning them and logging workers=20. Runs from heal20 every tick; prints one word for
the heal20 log line: 'STATE ok' or 'STATE rebuilt N'.
"""
import json
import os

S = r"C:\px-signup\autojoin_state.json"
R = r"C:\px-signup\autojoin_results.jsonl"


def valid():
    try:
        with open(S, encoding="utf-8") as fh:
            st = json.load(fh)
        return isinstance(st, dict) and len(st) > 0
    except Exception:
        return False


def main():
    if valid():
        print("STATE ok")
        return
    st = {}
    for line in open(R, encoding="utf-8", errors="ignore"):
        line = line.strip()
        if line:
            r = json.loads(line)
            st[r["name"]] = r
    tmp = S + ".guard.tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(st, fh, indent=1)
    os.replace(tmp, S)
    print("STATE rebuilt %d" % len(st))


if __name__ == "__main__":
    main()
