"""Hand new, rested accounts to the local database instead of ZeroFarm.

Replaces the POST /accounts/import step: same eligibility rules (post-bypass
only, farmsync/skip lists, 20-40 min rest), same lines, but they go to
accounts_db.py which owns the ZeroFarm push.
"""
import json
import os
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import zerofarm_bridge as z

DB = r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado\accounts_db.py"
HANDED = "db_handed.json"
MAT = "db_maturity.json"

handed = set(json.load(open(HANDED))) if os.path.exists(HANDED) else set()
mat = json.load(open(MAT)) if os.path.exists(MAT) else {}

rows = z.read_created()          # bypass / farmsync / skip filters already applied
times = z.load_bypass_times()
now = time.time()
ready = []
for u, line in rows:
    if u in handed:
        continue
    if u not in mat:
        born = times.get(u)
        mat[u] = (born + z.REST2_MIN) if born else now
    if now >= mat[u]:
        ready.append(line)

if not ready:
    print("db intake: nothing ready")
    sys.exit(0)

payload = "\n".join(ready) + "\n"
r = subprocess.run([sys.executable, DB, "import", "-", "--source", "signup"],
                   input=payload, text=True, capture_output=True)
out = (r.stdout or "").strip() or (r.stderr or "").strip()
print(out)
if r.returncode == 0:
    handed |= {ln.split(":", 1)[0] for ln in ready}
    json.dump(sorted(handed), open(HANDED, "w"))
json.dump(mat, open(MAT, "w"))
sys.exit(0 if r.returncode == 0 else 1)
