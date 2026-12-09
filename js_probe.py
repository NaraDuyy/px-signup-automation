"""Run the noise payload on a live page and print the exception, if any."""
import json

import requests
from websocket import create_connection

import fingerprint as f

tabs = None
for port in range(9240, 9289):
    try:
        tabs = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=1.5).json()
        break
    except Exception:
        continue
if not tabs:
    raise SystemExit("no live CDP port")
print("port:", port)
page = next((t for t in tabs if t.get("type") == "page"), tabs[0])
ws = create_connection(page["webSocketDebuggerUrl"], timeout=10)
fp = f.profile(424242)
src = f.NOISE_JS.replace("__FP__", json.dumps(fp))
print("payload bytes:", len(src), "| starts:", src[:60].replace("\n", " "))
ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                    "params": {"expression": src, "returnByValue": True}}))
while True:
    m = json.loads(ws.recv())
    if m.get("id") == 1:
        print("exceptionDetails:", json.dumps(m.get("result", {}).get("exceptionDetails"))[:600])
        print("value:", json.dumps(m.get("result", {}).get("result"))[:300])
        break
# what the page reports now
ws.send(json.dumps({"id": 2, "method": "Runtime.evaluate",
                    "params": {"expression": "JSON.stringify({cores:navigator.hardwareConcurrency,"
                                             "w:screen.width,h:screen.height,"
                                             "tz:Intl.DateTimeFormat().resolvedOptions().timeZone,"
                                             "wv:!!window.__fp})", "returnByValue": True}}))
while True:
    m = json.loads(ws.recv())
    if m.get("id") == 2:
        print("after:", m.get("result", {}).get("result", {}).get("value"))
        break
ws.close()
