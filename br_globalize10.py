"""Globalize the 10 newest un-globalized accounts through BR exits.

Uses globalize.globalize() (the same 3-call API exchange as production) but
routes each account through a Nettify BR proxy so the account is traded from a
Brazilian IP rather than the US datacenter pool.
"""
import json
import sys
import time

import globalize as G

NEED = int(sys.argv[1]) if len(sys.argv) > 1 else 10

proxies = []
for ln in open("br_pool.txt", encoding="utf-8", errors="replace"):
    ln = ln.strip()
    if ln and not ln.startswith("#"):
        proxies.append(ln)
if not proxies:
    raise SystemExit("no BR proxies in br_pool.txt")
print(f"BR exits: {len(proxies)}")

done = G.users_of("bypass_result.txt")
accts = []
for line in G.read_lines("created.txt"):
    parts = line.split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        accts.append(parts)

pick, seen = [], set()
for user, pwd, ck in reversed(accts):          # newest first
    key = user.lower()
    if key in seen or user in done:
        continue
    seen.add(key)
    pick.append((user, pwd, ck))
    if len(pick) >= NEED:
        break

if not pick:
    raise SystemExit("nothing new to globalize")
print(f"selected {len(pick)} account(s); newest first")

ok = bad = 0
results = []
for i, (user, pwd, ck) in enumerate(pick):
    px = proxies[i % len(proxies)]
    city = px.split("@")[-1] if "@" in px else "br"
    t0 = time.time()
    try:
        new, stage = G.globalize(ck, px)
    except Exception as e:
        new, stage = None, "exc_" + type(e).__name__
    dur = round(time.time() - t0, 1)
    if new:
        with open(G.BASE / "bypass_result.txt", "a", encoding="utf-8") as f:
            f.write(f"{user}:{pwd}:{new}\n")
        with open(G.BASE / "bypass_at.jsonl", "a", encoding="utf-8") as f:
            f.write(json.dumps({"user": user, "ts": time.time(), "src": "api-br"}) + "\n")
        ok += 1
        results.append((user, "OK", dur, "BR"))
        print(f"  OK   {user:22s} {dur:5.1f}s  BR")
    else:
        bad += 1
        with open(G.BASE / "globalize_fail.jsonl", "a", encoding="utf-8") as f:
            f.write(json.dumps({"user": user, "stage": stage, "ts": time.time(),
                                "via": "br"}) + "\n")
        results.append((user, stage, dur, "BR"))
        print(f"  FAIL {user:22s} {dur:5.1f}s  {stage}")

print(f"\nBR globalize: ok={ok} fail={bad} of {len(pick)}")
for u, st, d, _ in results:
    print(f"  {u:22s} {st}")
