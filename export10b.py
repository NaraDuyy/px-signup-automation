"""Export 10 random accounts, verified alive, globalized ones first.

Pool A: unique accounts in bypass_result.txt (post-globalize cookies).
Pool B: everything else in created.txt.
Each pick is verified with /users/authenticated before it is exported.
"""
import random
import re

import requests

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
proxies = [f"http://{user}-geo-us-sess-exp{i}-life-600:{pwd}@{host}:{port}"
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


glob_rows = load("bypass_result.txt")
glob_names = {r[0].lower() for r in glob_rows}
created_rows = [r for r in load("created.txt") if r[0].lower() not in glob_names]
print(f"pool: {len(glob_rows)} globalized + {len(created_rows)} created-only")

random.shuffle(created_rows)
candidates = glob_rows + created_rows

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
        src_tag = "globalized" if uname.lower() in glob_names else "created-only"
        print(f"  {len(out):2d}. {uname:22s} alive id={uid:12d} [{src_tag}]")

with open("export_10.txt", "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(out) + ("\n" if out else ""))
print(f"\nexported={len(out)} (probed {i} of {len(candidates)})")
