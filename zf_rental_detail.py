"""How are the rented boxes configured — which proxies/region do they run from?"""
import json
import sys

sys.path.insert(0, ".")
import zerofarm_bridge as z

z.load_env()

rentals = z.api("GET", "/rentals?status=active")
if isinstance(rentals, dict):
    rentals = rentals.get("rentals") or rentals.get("data") or []

for r in rentals[:3]:
    rid = r.get("id")
    print(f"\nrental {rid} game={r.get('game')} tabs={r.get('tabs')}")
    try:
        d = z.api("GET", f"/rentals/{rid}")
        if isinstance(d, dict) and "rental" in d:
            d = d["rental"]
        keep = {k: v for k, v in d.items()
                if any(s in k.lower() for s in
                       ("proxy", "region", "country", "geo", "ip", "box", "location"))}
        print("  fields:", json.dumps(keep)[:500])
    except SystemExit as e:
        print("  detail failed:", str(e)[:120])
