"""Replay the driver's exact pre-navigation sequence on one blank tab."""
import json
import time

import requests
from websocket import create_connection

import fingerprint as f

tab = port = None
for p in range(9240, 9288):
    try:
        tabs = requests.get(f"http://127.0.0.1:{p}/json/list", timeout=0.8).json()
    except Exception:
        continue
    cand = next((t for t in tabs if t.get("type") == "page" and t.get("url") == "about:blank"), None)
    if cand:
        tab, port = cand, p
        break
if not tab:
    raise SystemExit("no blank tab")
print("port:", port)
ws = create_connection(tab["webSocketDebuggerUrl"], timeout=15)


def call(i, method, params=None):
    ws.send(json.dumps({"id": i, "method": method, "params": params or {}}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m


n = 0
for dom in ("Page.enable", "Network.enable"):
    n += 1
    r = call(n, dom)
    print(dom, "->", "ok" if "error" not in r else r["error"].get("message", "")[:60])

fp = f.profile(777)
src = f.NOISE_JS.replace("__FP__", json.dumps(fp))
n += 1
r = call(n, "Page.addScriptToEvaluateOnNewDocument", {"source": src})
print("addScript ->", "ok" if "error" not in r else r["error"].get("message", "")[:60])
n += 1
r = call(n, "Runtime.evaluate", {"expression": src, "returnByValue": True})
print("live eval ->", "ok" if "error" not in r else r["error"].get("message", "")[:60])
n += 1
r = call(n, "Runtime.evaluate", {"expression": "location.href='https://www.roblox.com/createaccount'; 'go'",
                                 "returnByValue": True})
print("nav ->", json.dumps(r.get("result", {}).get("result", {}))[:120])
for i in range(6):
    time.sleep(2)
    n += 1
    r = call(n, "Runtime.evaluate", {"expression": "location.href+'|'+document.readyState+'|'"
                                                "+document.querySelectorAll('input').length",
                                     "returnByValue": True})
    print(f"t+{(i+1)*2}s", r.get("result", {}).get("result", {}).get("value"))
ws.close()
