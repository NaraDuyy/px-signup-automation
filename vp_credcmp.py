"""Did the 03:19 service change actually change the credentials?

Compares each service's username/password with what vp_refill.py uses, printing
only equality (never the values).
"""
import hashlib
import pathlib
import re

import requests

BASE = "https://vaultproxies.net"
key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    if line.strip().startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break


def h(s):
    return hashlib.sha256(str(s).encode()).hexdigest()[:10] if s else "-"


src = pathlib.Path("vp_refill_remote.py").read_text(encoding="utf-8")
cur_u = re.search(r'USER\s*=\s*"([^"]+)"', src).group(1)
cur_p = re.search(r'PWD\s*=\s*"([^"]+)"', src).group(1)
print(f"vp_refill user_hash={h(cur_u)} pwd_hash={h(cur_p)}")

r = requests.get(BASE + "/api/customer/services", headers={"X-API-Key": key}, timeout=40)
for s in r.json().get("services", r.json()):
    if not isinstance(s, dict):
        continue
    u = s.get("username", "")
    p = s.get("password", "")
    print(f"  svc {s.get('id')} {str(s.get('start_at'))[:16]} plan={s.get('plan_key')} "
          f"user_hash={h(u)} same_user={u == cur_u} same_pwd={p == cur_p} "
          f"status={s.get('status')} units={s.get('purchased_units')}")
