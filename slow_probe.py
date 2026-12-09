"""Poll one live page: how long until it is really loaded, and what it shows."""
import json
import time

import requests
from websocket import create_connection

tab = port = None
for p in range(9240, 9288):
    try:
        tabs = requests.get(f"http://127.0.0.1:{p}/json/list", timeout=1.0).json()
    except Exception:
        continue
    cand = next((t for t in tabs if t.get("type") == "page" and "roblox.com" in t.get("url", "")), None)
    if cand:
        tab, port = cand, p
        break
if not tab:
    raise SystemExit("no roblox tab")
ws = create_connection(tab["webSocketDebuggerUrl"], timeout=10)
print("port:", port, "url:", tab["url"][:70])


def call(i, expr):
    ws.send(json.dumps({"id": i, "method": "Runtime.evaluate",
                        "params": {"expression": expr, "returnByValue": True}}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m.get("result", {}).get("result", {}).get("value")


t0 = time.time()
for i in range(14):
    v = call(i, "JSON.stringify({rs:document.readyState, u:location.pathname,"
                " n:document.querySelectorAll('input').length,"
                " t:(document.title||'').slice(0,40)})")
    print(f"t+{int(time.time()-t0):3d}s {v}")
    if v and '"n":0' not in v and '"rs":"complete"' in v:
        break
    time.sleep(5)
ws.close()
