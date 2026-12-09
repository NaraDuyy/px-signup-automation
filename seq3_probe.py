"""Replay the driver's FULL apply() on a blank tab, then navigate."""
import itertools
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
ids = itertools.count(1)


def call(method, params=None):
    i = next(ids)
    ws.send(json.dumps({"id": i, "method": method, "params": params or {}}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            if "error" in m:
                raise RuntimeError(f"{method}: {m['error'].get('message','')[:70]}")
            return m.get("result", {})


call("Page.enable")
call("Network.enable")
fp = f.profile(777)
fails = f.apply(ws, lambda _ws, m, p=None: call(m, p), fp)
print("apply fails:", fails)
call("Runtime.evaluate", {"expression": "location.href='https://www.roblox.com/createaccount'; 'go'"})
for i in range(7):
    time.sleep(2)
    r = call("Runtime.evaluate", {"expression": "location.href.slice(0,40)+'|'+document.readyState+'|'"
                                               "+document.querySelectorAll('input').length+'|'"
                                               "+navigator.hardwareConcurrency+'|'+screen.width",
                                  "returnByValue": True})
    print(f"t+{(i+1)*2}s", r["result"].get("value"))
ws.close()
