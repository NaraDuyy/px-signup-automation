"""Why are the accounts in 'issue'? Print statusDetail for a sample."""
import collections
import json
import sys

sys.path.insert(0, ".")
import zerofarm_bridge as z

z.load_env()

data = z.api("GET", "/accounts?pageSize=100")
items = data.get("accounts") or data.get("items") or []
print(f"sampled {len(items)} account(s)\n")

kinds = collections.Counter(a.get("status") for a in items)
print("status counts:", dict(kinds))

details = collections.Counter()
for a in items:
    if a.get("status") == "issue":
        details[str(a.get("statusDetail"))[:80]] += 1
print("\nissue reasons:")
for d, n in details.most_common(8):
    print(f"  {n:3d} x {d}")

print("\nsample issue rows:")
for a in items:
    if a.get("status") == "issue":
        print(" ", json.dumps({k: a.get(k) for k in
              ("username", "status", "statusDetail", "lastSeenAt", "game")})[:220])
        break
