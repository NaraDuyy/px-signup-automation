"""Distribution across live windows: which page state, and is the spoof live?"""
import json

import requests
from websocket import create_connection

tally = {}
spoofed = real = 0
for p in range(9240, 9288):
    try:
        tabs = requests.get(f"http://127.0.0.1:{p}/json/list", timeout=0.8).json()
    except Exception:
        continue
    tab = next((t for t in tabs if t.get("type") == "page"), None)
    if not tab:
        continue
    try:
        ws = create_connection(tab["webSocketDebuggerUrl"], timeout=4)
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate", "params": {
            "expression": "JSON.stringify({u:location.href.slice(0,40),"
                          "n:document.querySelectorAll('input').length,"
                          "c:navigator.hardwareConcurrency,s:screen.width})",
            "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                break
        ws.close()
        v = json.loads(m["result"]["result"]["value"])
        key = "error" if v["u"].startswith("chrome-error") else (
            "about:blank" if v["u"] == "about:blank" else
            ("form" if v["n"] > 0 else "nofields"))
        tally[key] = tally.get(key, 0) + 1
        if v["c"] == 36:
            real += 1
        else:
            spoofed += 1
    except Exception as e:
        tally["dead"] = tally.get("dead", 0) + 1
print("states:", tally)
print(f"cores real(36)={real} spoofed={spoofed}")
