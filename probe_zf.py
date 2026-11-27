"""Introspect the ZeroFarm API: identity, docs, and bulk-import limits."""
import json
import sys

import requests

sys.path.insert(0, ".")
import zerofarm_bridge as z  # noqa: E402

try:
    z.load_env()
except Exception as e:
    print("load_env:", type(e).__name__)

try:
    me = z.api("GET", "/me")
    print("ME:", json.dumps(me)[:300])
except SystemExit as e:
    print("ME failed:", str(e)[:200])

hdr = {"Authorization": "Bearer " + z.key()}
for path in ("/openapi.json", "/docs", "/swagger.json", "/import/bulk",
             "/accounts/bulk", "/accounts/import/bulk"):
    try:
        r = requests.get(z.BASE + path, headers=hdr, timeout=15)
        print(f"GET {path} -> {r.status_code} {r.text[:100]!r}")
    except Exception as e:
        print(f"GET {path} -> {type(e).__name__}")

# does import accept a large text payload? use known-duplicate lines so nothing
# new is added: duplicates are reported back rather than imported
try:
    lines = [l.strip() for l in open("zerofarm_skip.txt", encoding="utf-8",
                                     errors="replace").read().splitlines() if l.strip()]
    sample = lines[:200]
    print("testing bulk import with", len(sample), "known account lines")
    r = requests.post(z.BASE + "/accounts/import", headers=hdr,
                      json={"folderId": 0, "text": "\n".join(sample)}, timeout=60)
    print("POST /accounts/import ->", r.status_code, r.text[:300])
except SystemExit as e:
    print("import test failed:", str(e)[:200])
except Exception as e:
    print("import test error:", type(e).__name__, str(e)[:120])
