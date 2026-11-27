"""How many accounts can one /accounts/import request carry?

Uses deliberately invalid cookie values, so the server validates the payload
shape/size but imports nothing (no pollution).
"""
import json
import sys

import requests

sys.path.insert(0, ".")
import zerofarm_bridge as z  # noqa: E402

z.load_env()
hdr = {"Authorization": "Bearer " + z.key(), "Content-Type": "application/json"}

folders = z.api("GET", "/folders")
if isinstance(folders, dict):
    folders = folders.get("folders") or folders.get("data") or []
print("folders:", json.dumps(folders)[:200])
fid = None
if folders:
    fid = folders[0].get("id") or folders[0].get("_id")
print("using folderId:", fid, type(fid).__name__)
if not fid:
    raise SystemExit("no folder to test with")

for n in (200, 500, 1000):
    lines = ["Probe%05d:Passw0rd123:invalidcookie" % i for i in range(n)]
    try:
        r = requests.post(z.BASE + "/accounts/import", headers=hdr,
                          json={"folderId": str(fid), "text": "\n".join(lines)},
                          timeout=120)
        print(f"n={n} -> {r.status_code} {r.text[:220]}")
    except Exception as e:
        print(f"n={n} -> {type(e).__name__}: {str(e)[:120]}")
