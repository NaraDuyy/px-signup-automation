import json
import sys

sys.path.insert(0, ".")
import zerofarm_bridge as z  # noqa: E402

z.load_env()
rs = z.api("GET", "/rentals?status=active")
rs = rs.get("rentals") or rs.get("data") or []
print("rentals:", len(rs))
rid = rs[0]["id"]
r = z.api("GET", "/accounts?rentalId=%s&bucket=stallboxes&pageSize=5" % rid)
print("KEYS:", list(r.keys())[:12])
print("accounts_len:", len(r.get("accounts") or []))
print("total:", r.get("total"), "count:", r.get("count"))
print("sample:", json.dumps(r)[:300])
