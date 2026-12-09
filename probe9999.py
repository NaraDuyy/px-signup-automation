"""Exact driver call on the probe page: print exceptionDetails, not just the value."""
import json
import time

import requests
from websocket import create_connection

tabs = requests.get("http://127.0.0.1:9999/json/list", timeout=3).json()
page = next((t for t in tabs if t.get("type") == "page"), tabs[0])
print("target:", page.get("url", "")[:50])
ws = create_connection(page["webSocketDebuggerUrl"], timeout=10)


def call(i, method, params):
    ws.send(json.dumps({"id": i, "method": method, "params": params}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m


print("Page.enable:", json.dumps(call(1, "Page.enable"))[:100])
r = call(2, "Runtime.evaluate", {"expression": "location.href = 'https://www.roblox.com/createaccount'; 'go'",
                                 "returnByValue": True, "awaitPromise": True})
print("eval:", json.dumps(r.get("result"))[:500])
time.sleep(5)
r = call(3, "Runtime.evaluate", {"expression": "location.href.slice(0,45)+'|'+document.readyState",
                                 "returnByValue": True})
print("after:", r.get("result", {}).get("result", {}).get("value"))
ws.close()
