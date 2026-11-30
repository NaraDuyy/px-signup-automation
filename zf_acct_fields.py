"""What region/proxy does ZeroFarm run an account on? Dump the account record's
fields (values redacted except geo/status) so we can see where it plays from."""
import json
import sys

sys.path.insert(0, ".")
import zerofarm_bridge as z

z.load_env()

data = z.api("GET", "/accounts?pageSize=3")
items = data.get("accounts") or data.get("items") or []
print(f"returned {len(items)} account(s)\n")
for a in items:
    print("fields:", sorted(a.keys()))
    show = {}
    for k, v in a.items():
        lk = k.lower()
        if any(t in lk for t in ("proxy", "region", "country", "geo", "location", "box", "server", "status", "game", "username")):
            show[k] = v
        elif isinstance(v, str) and len(v) > 120:
            show[k] = f"<{len(v)} chars>"
    print("  ", json.dumps(show)[:600])
    for k in ("username", "status", "proxyRegion", "region", "country", "serverId", "game"):
        if k in a:
            print(f"   {k}: {a[k]}")
    print()
