"""What is actually on the page that has zero inputs?"""
import json

import requests
from websocket import create_connection

tab = port = None
for p in range(9240, 9288):
    try:
        tabs = requests.get(f"http://127.0.0.1:{p}/json/list", timeout=1.0).json()
    except Exception:
        continue
    cand = next((t for t in tabs if t.get("type") == "page" and "roblox" in t.get("url", "")), None)
    if cand:
        tab, port = cand, p
        break
if not tab:
    raise SystemExit("no roblox tab")
ws = create_connection(tab["webSocketDebuggerUrl"], timeout=10)
ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate", "params": {
    "expression": "JSON.stringify({u:location.href,t:document.title,"
                  "txt:(document.body?document.body.innerText:'').replace(/\\s+/g,' ').slice(0,220),"
                  "n:document.querySelectorAll('input').length,"
                  "cores:navigator.hardwareConcurrency,sw:screen.width,sh:screen.height})",
    "returnByValue": True}}))
while True:
    m = json.loads(ws.recv())
    if m.get("id") == 1:
        print("port", port, m.get("result", {}).get("result", {}).get("value"))
        break
ws.close()
