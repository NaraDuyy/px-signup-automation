"""Explain the ZeroFarm wallet vs active rentals."""
import json
import pathlib
import sys

sys.path.insert(0, ".")
import zerofarm_bridge as z  # noqa: E402

z.load_env()

me = z.api("GET", "/me")
print(f"balance: ${me.get('balanceMinor', 0)/100:.2f} ({me.get('balanceMinor')} minor units, {me.get('currency')})")

rentals = z.api("GET", "/rentals?status=active")
if isinstance(rentals, dict):
    rentals = rentals.get("rentals") or rentals.get("data") or []
print(f"\nactive rentals: {len(rentals)}")
for r in rentals:
    print("  id=%s game=%s tabs=%s weeks?=%s autoRenew=%s created=%s ends=%s name=%s" % (
        r.get("id"), r.get("game"), r.get("tabs"), r.get("weeks"),
        r.get("autoRenew"), str(r.get("createdAt"))[:19], str(r.get("endsAt"))[:19],
        r.get("name")))

try:
    tx = z.api("GET", "/transactions")
    tx = tx.get("transactions") or tx.get("data") or tx
    print(f"\nlast transactions ({len(tx)}):")
    for t in tx[:12]:
        print("  %s  %s  %s  %s" % (str(t.get("createdAt"))[:19], t.get("kind"),
                                    t.get("amountMinor"), t.get("note") or t.get("description") or ""))
except SystemExit as e:
    print("transactions failed:", str(e)[:150])

try:
    pr = z.api("GET", "/pricing")
    print("\npricing limits:", json.dumps({k: pr.get(k) for k in
          ("currency", "limits", "vndRate") if k in pr})[:300])
except SystemExit as e:
    print("pricing failed:", str(e)[:150])
