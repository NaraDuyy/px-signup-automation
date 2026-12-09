"""Ask each live CDP target what its document actually is."""
import json
import urllib.request

import requests

TARGETS = "http://127.0.0.1:{port}/json/list"
for port in range(9240, 9262):
    try:
        lst = requests.get(TARGETS.format(port=port), timeout=3).json()
    except Exception:
        continue
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        print(f"{port}: no page target")
        continue
    t = pages[0]
    ws = t["webSocketDebuggerUrl"]
    try:
        from websocket import create_connection
        c = create_connection(ws, timeout=6)
        c.send(json.dumps({"id": 1, "method": "Runtime.evaluate", "params": {
            "expression": "JSON.stringify({u:document.URL,r:document.readyState,t:document.title,l:document.body?document.body.innerText.length:-1})",
            "returnByValue": True}}))
        while True:
            msg = json.loads(c.recv())
            if msg.get("id") == 1:
                v = msg["result"]["result"].get("value", "?")
                print(f"{port}: {v}")
                break
        c.close()
    except Exception as e:
        print(f"{port}: {t.get('url','?')[:60]} ERR {type(e).__name__}")
