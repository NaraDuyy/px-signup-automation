"""Rebuild autojoin_state.json from the durable append-only autojoin_results.jsonl.

Needed because autojoin_state.json was zero-filled (all NUL bytes) at 04:57 12-19 and
every worker now dies at startup: RuntimeError: state unreadable: JSONDecodeError.
Rule: same as the running system - last record per account name wins.
"""
import json
import os
import collections

R = r"C:\px-signup\autojoin_results.jsonl"
S = r"C:\px-signup\autojoin_state.json"

st = {}
n = 0
for line in open(R, encoding="utf-8", errors="ignore"):
    line = line.strip()
    if not line:
        continue
    r = json.loads(line)
    n += 1
    st[r["name"]] = r

tmp = S + ".rebuild.tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(st, f, indent=1)
os.replace(tmp, S)
print("REBUILT from", n, "records ->", len(st), "accounts", dict(collections.Counter(v.get("final") for v in st.values())))
