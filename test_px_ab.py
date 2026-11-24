"""A/B: capzy (proxied) vs halva (proxyless) on the SAME exits. No secrets printed."""
import pathlib
import subprocess
import time

import px_solver

ENV = {}
for line in pathlib.Path(".env").read_text(encoding="utf-8").splitlines():
    if "=" in line and not line.strip().startswith("#"):
        k, _, v = line.partition("=")
        ENV[k.strip()] = v.strip()
HALVA = ENV.get("PX_SOLVER_KEY", "")
APP = ENV.get("PX_APP_ID", "PXbf8PROpW")

CAPZY = ""
for line in pathlib.Path(r"C:/Users/ADMIN/Desktop/API_KEYS_capzy_solvehub.txt").read_text(encoding="utf-8").splitlines():
    if line.startswith("CAPZY_KEY="):
        CAPZY = line.split("=", 1)[1].strip()
print("capzy key loaded:", bool(CAPZY), "| halva key loaded:", bool(HALVA))

SSH = ["ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=15",
       "-i", str(pathlib.Path.home() / ".ssh" / "win10new_ed25519")]
r = subprocess.run(SSH + ["Duy@192.168.184.141",
                          "Get-Content C:\\px-signup\\proxy.txt -TotalCount 6"],
                   capture_output=True, text=True)
lines = [l.strip() for l in (r.stdout or "").replace("\r", "").splitlines() if "@" in l][:6]
print("exits pulled:", len(lines))

URL = "https://www.roblox.com/createaccount"
res = {"capzy": [0, 0], "halva": [0, 0]}   # [ok, total]

for i, line in enumerate(lines, 1):
    user, port = line.rsplit(":", 1)
    proxy = (user if "://" in user else "http://" + user) + ":" + port
    for provider, key in (("capzy", CAPZY), ("halva", HALVA)):
        if not key:
            continue
        t0 = time.time()
        res[provider][1] += 1
        try:
            out = px_solver.solve_px(provider, URL, proxy, key, APP)
            cks = out.get("cookies") or {}
            ok = "_px3" in cks
            res[provider][0] += ok
            print(f"  exit{i} {provider:6} {'OK ' if ok else 'no-px3'} {time.time()-t0:5.1f}s cookies={len(cks)}")
        except Exception as e:
            print(f"  exit{i} {provider:6} ERR {type(e).__name__}: {str(e)[:110]}")

for p, (ok, tot) in res.items():
    if tot:
        print(f"SUMMARY {p}: {ok}/{tot} usable ({100*ok/tot:.0f}%)")
