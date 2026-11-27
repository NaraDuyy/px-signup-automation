"""ZeroFarm monitoring that uses the server's own numbers.

- import history: lines / accepted / rejected by reason (server truth, not our log)
- stallboxes:   accounts whose join keeps failing with "connection stalled",
                which ZeroFarm attributes to their proxies -- a real proxy grade
- folder counts: total / running / issue / idle per folder
"""
import json
import sys

sys.path.insert(0, ".")
import zerofarm_bridge as z  # noqa: E402

z.load_env()


def show(title, obj, limit=400):
    print(f"== {title}")
    print(json.dumps(obj)[:limit])


try:
    me = z.api("GET", "/me")
    print(f"balance_usd={me.get('balanceMinor', 0)/100:.2f}")
except SystemExit as e:
    print("me failed:", str(e)[:120])

try:
    hist = z.api("GET", "/accounts/import-history")
    imports = hist.get("imports") or []
    print(f"== import history ({len(imports)} runs)")
    for i in imports:
        acc = i.get("accepted")
        rej = i.get("rejected") or {}
        print(f"  {i.get('at','')[:19]} lines={i.get('lines')} accepted={acc} "
              f"rejected={rej} error={i.get('error')}")
except SystemExit as e:
    print("import-history failed:", str(e)[:160])

try:
    folders = z.api("GET", "/folders")
    if isinstance(folders, dict):
        folders = folders.get("folders") or folders.get("data") or []
    print(f"== folders ({len(folders)})")
    for f in folders[:5]:
        c = f.get("counts") or {}
        print(f"  {f.get('name')}: total={c.get('total')} running={c.get('running')} "
              f"issue={c.get('issue')} idle={c.get('idle')} locked7d={f.get('locked7d')}")
except SystemExit as e:
    print("folders failed:", str(e)[:160])

try:
    rentals = z.api("GET", "/rentals?status=active")
    if isinstance(rentals, dict):
        rentals = rentals.get("rentals") or rentals.get("data") or []
    print(f"== active rentals: {len(rentals)}")
    for r in rentals[:6]:
        rid = r.get("id")
        name = r.get("name") or r.get("game")
        try:
            st = z.api("GET", f"/accounts?rentalId={rid}&bucket=stallboxes&pageSize=1")
            total = st.get("total") or st.get("totalCount") or "?"
        except SystemExit:
            total = "err"
        print(f"  {name} id={rid} stallboxes={total}")
except SystemExit as e:
    print("rentals failed:", str(e)[:160])
except Exception as e:
    print("rentals error:", type(e).__name__, str(e)[:120])
