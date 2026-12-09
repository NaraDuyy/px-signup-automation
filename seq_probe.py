"""Does addScriptToEvaluateOnNewDocument actually fire on this WebView2 build?"""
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
print("port:", port, tab["url"][:60])
ws = create_connection(tab["webSocketDebuggerUrl"], timeout=15)


def call(i, method, params=None):
    ws.send(json.dumps({"id": i, "method": method, "params": params or {}}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m


print("Page.enable:", json.dumps(call(1, "Page.enable"))[:120])
r = call(2, "Page.addScriptToEvaluateOnNewDocument",
         {"source": "window.__mark = 42; try { Object.defineProperty(navigator,'hardwareConcurrency',{get:()=>4}); } catch(e) {}"})
print("addScript:", json.dumps(r)[:200])
call(3, "Page.reload", {"ignoreCache": False})
time.sleep(6)
r = call(4, "Runtime.evaluate", {"expression":
         "JSON.stringify({mark: window.__mark||null, cores: navigator.hardwareConcurrency,"
         " rs: document.readyState})", "returnByValue": True})
print("after reload:", r.get("result", {}).get("result", {}).get("value"))
ws.close()
