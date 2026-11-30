"""Export 10 more random accounts (excluding the first batch) and report the
ZeroFarm totals. Read-only apart from writing the new export file.
"""
import json
import os
import random
import re

import requests

# --- proxies (read-only use of the production pool) -------------------------
src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
proxies = [f"http://{user}-geo-us-sess-more{i}-life-600:{pwd}@{host}:{port}"
           for i in range(4)]


def load(path):
    rows, seen = [], set()
    for line in open(path, encoding="utf-8", errors="replace"):
        parts = line.rstrip("\n").split(":", 2)
        if len(parts) == 3 and "_|WARNING:" in parts[2]:
            u = parts[0].lower()
            if u in seen:
                continue
            seen.add(u)
            rows.append(parts)
    return rows


previous = set()
if os.path.exists("export_10.txt"):
    for line in open("export_10.txt", encoding="utf-8", errors="replace"):
        if line.strip():
            previous.add(line.split(":", 1)[0].lower())

glob_rows = load("bypass_result.txt")
glob_names = {r[0].lower() for r in glob_rows}
created_rows = [r for r in load("created.txt") if r[0].lower() not in glob_names]
random.shuffle(created_rows)
candidates = [r for r in glob_rows + created_rows if r[0].lower() not in previous]
print(f"pool: {len(candidates)} candidate(s), already exported: {len(previous)}")

out, i = [], 0
for uname, p, ck in candidates:
    if len(out) >= 10:
        break
    px = proxies[i % len(proxies)]
    i += 1
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": ck},
                         proxies={"http": px, "https": px}, timeout=25)
        ok = r.ok
        uid = r.json().get("id") if ok else None
    except Exception:
        ok, uid = False, None
    if ok:
        out.append(f"{uname}:{p}:{ck}")
        tag = "globalized" if uname.lower() in glob_names else "created-only"
        print(f"  {len(out):2d}. {uname:22s} alive id={uid:12d} [{tag}]")

with open("export_10_more.txt", "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(out) + ("\n" if out else ""))
print(f"exported={len(out)} (probed {i})")

# --- ZeroFarm totals --------------------------------------------------------
env = {}
for line in open(".env", encoding="utf-8", errors="replace"):
    if "=" in line and not line.strip().startswith("#"):
        k, _, v = line.partition("=")
        env[k.strip()] = v.strip()
key = env.get("ZEROFARM_API_KEY", "")
api = env.get("ZEROFARM_BASE_URL", "https://farm.zeropoint.to/api/v1")
H = {"Authorization": f"Bearer {key}"}

me = requests.get(f"{api}/me", headers=H, timeout=30).json()
print(f"\nzerofarm balance: ${me.get('balanceMinor', 0)/100:.2f}")

folders = requests.get(f"{api}/folders", headers=H, timeout=30)
fdata = folders.json() if folders.ok else {}
items = fdata.get("folders") or fdata.get("items") or fdata
if isinstance(items, dict):
    items = [items]
total = running = issue = 0
for f in items:
    t = f.get("total") or f.get("count") or 0
    total += t
    running += f.get("running") or 0
    issue += f.get("issue") or 0
    print(f"  folder {f.get('name')}: total={t} running={f.get('running')} issue={f.get('issue')}")
print(f"folders_total={total} running={running} issue={issue}")

try:
    hist = requests.get(f"{api}/accounts/import-history", headers=H, timeout=30).json()
    runs = hist.get("runs") or hist.get("history") or hist.get("items") or []
    lines = sum(r.get("lines", 0) for r in runs)
    acc = sum(r.get("accepted", 0) for r in runs)
    print(f"import-history: {len(runs)} run(s), lines={lines} accepted={acc}")
except Exception as e:
    print("import-history failed:", type(e).__name__)
