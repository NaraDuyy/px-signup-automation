"""A/B: solvehub (tiam, docs-correct) vs halva, on the same exits. No secrets printed."""
import json
import pathlib
import subprocess
import time
import uuid

import requests

URL = "https://www.roblox.com/createaccount"
APP = "PXbf8PROpW"
KEY = ""   # loaded from .env below (never hardcode a vendor key)
BASE = "https://www.tiam.codes"

ENV = {}
for line in pathlib.Path(".env").read_text(encoding="utf-8").splitlines():
    if "=" in line and not line.strip().startswith("#"):
        k, _, v = line.partition("=")
        ENV[k.strip()] = v.strip()
HALVA = ENV.get("PX_SOLVER_KEY", "")
KEY = ENV.get("SOLVEHUB_KEY", "")

import px_solver

S = requests.Session()
S.trust_env = False


def solvehub(proxy_line, timeout=150):
    user, port = proxy_line.rsplit(":", 1)
    p = px_solver.parse_proxy(user if "://" in user else "http://" + user)
    task = {"websiteURL": URL, "websiteKey": APP,
            "proxyType": "http", "proxyAddress": p["host"], "proxyPort": str(port)}
    if p.get("login"):
        task["proxyLogin"] = p["login"]
        task["proxyPassword"] = p["password"]
    h = {"Authorization": f"Bearer {KEY}", "Content-Type": "application/json",
         "Idempotency-Key": uuid.uuid4().hex}
    r = S.post(f"{BASE}/v1/tasks", headers=h,
               json={"type": "perimeterx", "task": task}, timeout=40)
    if r.status_code >= 400:
        raise RuntimeError(f"create HTTP {r.status_code} {r.text[:160]}")
    j = r.json()
    tid = j.get("taskId") or j.get("id")
    if not tid:
        raise RuntimeError(f"no taskId {str(j)[:160]}")
    t0 = time.time()
    while time.time() - t0 < timeout:
        time.sleep(2)
        q = S.get(f"{BASE}/v1/tasks/{tid}",
                  headers={"Authorization": f"Bearer {KEY}"}, timeout=30).json()
        st = (q.get("status") or "").lower()
        if st == "completed":
            sol = q.get("solution") or {}
            return sol, time.time() - t0
        if st in ("failed", "cancelled"):
            raise RuntimeError(f"{st}: {q.get('errorCode') or q.get('error') or str(q)[:120]}")
    raise TimeoutError("solvehub timeout")


SSH = ["ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=15",
       "-i", str(pathlib.Path.home() / ".ssh" / "win10new_ed25519")]
r = subprocess.run(SSH + ["Duy@192.168.184.141",
                          "Get-Content C:\\px-signup\\proxy.txt -TotalCount 6"],
                   capture_output=True, text=True)
exits = [l.strip() for l in (r.stdout or "").replace("\r", "").splitlines() if l.strip()][:6]
print("exits pulled:", len(exits), flush=True)

tot = {"solvehub": [0, 0], "halva": [0, 0]}

# show the solution shape once, keys only
shape_shown = False
for i, line in enumerate(exits, 1):
    # solvehub
    tot["solvehub"][1] += 1
    try:
        sol, secs = solvehub(line)
        keys = sorted(sol) if isinstance(sol, dict) else type(sol).__name__
        ck = sol.get("cookies") if isinstance(sol, dict) else None
        ok = bool(ck and "_px3" in ck)
        tot["solvehub"][0] += ok
        print(f"  exit{i} solvehub {'OK ' if ok else 'no-px3'} {secs:5.1f}s keys={keys}", flush=True)
        if not shape_shown:
            shape_shown = True
            print(f"     solution shape: {keys}", flush=True)
    except Exception as e:
        print(f"  exit{i} solvehub ERR {type(e).__name__}: {str(e)[:120]}", flush=True)

    # halva on the same exit
    tot["halva"][1] += 1
    user, port = line.rsplit(":", 1)
    proxy = (user if "://" in user else "http://" + user) + ":" + port
    t0 = time.time()
    try:
        out = px_solver.solve_px("halva", URL, proxy, HALVA, APP)
        ok = "_px3" in (out.get("cookies") or {})
        tot["halva"][0] += ok
        print(f"  exit{i} halva    {'OK ' if ok else 'no-px3'} {time.time()-t0:5.1f}s", flush=True)
    except Exception as e:
        print(f"  exit{i} halva    ERR {type(e).__name__}: {str(e)[:110]}", flush=True)

for p, (ok, n) in tot.items():
    if n:
        print(f"SUMMARY {p}: {ok}/{n} usable ({100*ok/n:.0f}%)")
