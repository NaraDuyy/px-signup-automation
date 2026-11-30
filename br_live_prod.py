"""BR globalize using production's own globalize() on live cookies only."""
import json
import sys
import time

import requests

import globalize as G

NEED = int(sys.argv[1]) if len(sys.argv) > 1 else 10
br = [ln.strip() for ln in open("br_pool.txt", encoding="utf-8", errors="replace")
      if ln.strip() and not ln.startswith("#")]
print(f"BR exits: {len(br)}")

accts = []
for line in G.read_lines("created.txt"):
    parts = line.split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        accts.append(parts)
accts.reverse()

done = G.users_of("bypass_result.txt")
ok = stale = 0
tried = 0
for i, (user, pwd, ck) in enumerate(accts):
    if ok >= NEED or tried >= NEED * 4:
        break
    if user in done:
        continue
    tried += 1
    px = br[i % len(br)]
    try:
        a = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": ck},
                         proxies={"http": px, "https": px}, timeout=25)
        if not a.ok:
            stale += 1
            continue
    except Exception:
        stale += 1
        continue
    new, stage = G.globalize(ck, px)
    if new:
        with open(G.BASE / "bypass_result.txt", "a", encoding="utf-8") as f:
            f.write(f"{user}:{pwd}:{new}\n")
        with open(G.BASE / "bypass_at.jsonl", "a", encoding="utf-8") as f:
            f.write(json.dumps({"user": user, "ts": time.time(), "src": "api-br"}) + "\n")
        ok += 1
        print(f"  OK   {user:22s} BR ({len(new)} chars)")
    else:
        print(f"  FAIL {user:22s} {stage}")

print(f"\nBR: ok={ok} stale={stale} probed={tried}")
