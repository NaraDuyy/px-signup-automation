"""Does location.href navigation work from about:blank on a live WebView2 target?"""
import json
import time

import requests
from websocket import create_connection

TARGET = "https://www.roblox.com/createaccount"
tab = port = None
for p in range(9240, 9288):
    try:
        tabs = requests.get(f"http://127.0.0.1:{p}/json/list", timeout=1.0).json()
    except Exception:
        continue
    cand = next((t for t in tabs if t.get("type") == "page" and "about:blank" in t.get("url", "")), None)
    if cand:
        tab, port = cand, p
        break
if not tab:
    raise SystemExit("no about:blank tab")
print("port:", port, "| id:", tab["id"][:8])

ws = create_connection(tab["webSocketDebuggerUrl"], timeout=10)


def call(i, method, params):
    ws.send(json.dumps({"id": i, "method": method, "params": params}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m


expr = f"location.href = '{TARGET}'; 'go'"
r = call(1, "Runtime.evaluate", {"expression": expr, "returnByValue": True})
print("eval:", json.dumps(r.get("result"))[:400])
time.sleep(4)
r = call(2, "Runtime.evaluate", {"expression": "location.href + '|' + document.readyState",
                                 "returnByValue": True})
print("after:", json.dumps(r.get("result", {}).get("result", {}).get("value"))[:160])
ws.close()
