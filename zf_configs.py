"""Dump the rental config the running accounts use: proxy region, device, etc."""
import json
import sys

sys.path.insert(0, ".")
import zerofarm_bridge as z

z.load_env()

for path in ("/configs", "/config", "/accounts/configs"):
    try:
        data = z.api("GET", path)
    except SystemExit as e:
        print(path, "->", str(e)[:90])
        continue
    print(path, "->", type(data).__name__)
    items = data.get("configs") or data.get("items") or data
    if isinstance(items, dict):
        items = items.get("configs") or [items]
    if not isinstance(items, list):
        print("  raw:", json.dumps(data)[:300])
        continue
    print(f"  {len(items)} config(s)")
    for c in items[:2]:
        red = {}
        for k, v in c.items():
            if isinstance(v, str) and ("@" in v or "://" in v):
                red[k] = "<url-with-credentials>"
            elif isinstance(v, str) and len(v) > 120:
                red[k] = f"<{len(v)} chars>"
            else:
                red[k] = v
        print("  ", json.dumps(red)[:700])
    break
