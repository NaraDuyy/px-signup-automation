"""Screenshot live windows + dump their visible text."""
import base64
import json
import os
import sys

import requests
from websocket import create_connection

OUT = r"C:\px-signup\shots"
os.makedirs(OUT, exist_ok=True)
lo, hi, want = 9240, 9290, int(sys.argv[1]) if len(sys.argv) > 1 else 6

TEXT = ("(() => {const b=document.body;return JSON.stringify({u:document.URL,"
        "t:document.title,txt:b?b.innerText.replace(/\\s+/g,' ').slice(0,260):''})})()")

taken = 0
for port in range(lo, hi):
    if taken >= want:
        break
    try:
        lst = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=2).json()
    except Exception:
        continue
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        continue
    try:
        c = create_connection(pages[0]["webSocketDebuggerUrl"], timeout=8)
        c.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                           "params": {"expression": TEXT, "returnByValue": True}}))
        info = {}
        while True:
            m = json.loads(c.recv())
            if m.get("id") == 1:
                v = m["result"]["result"].get("value")
                info = json.loads(v) if v and v.startswith("{") else {}
                break
        c.send(json.dumps({"id": 2, "method": "Page.captureScreenshot",
                           "params": {"format": "png"}}))
        while True:
            m = json.loads(c.recv())
            if m.get("id") == 2:
                data = m["result"].get("data")
                if data:
                    fn = os.path.join(OUT, f"shot_{port}.png")
                    open(fn, "wb").write(base64.b64decode(data))
                    taken += 1
                    print(f"{port} {info.get('u','')[:45]} | {info.get('txt','')[:110]}")
                break
        c.close()
    except Exception as e:
        print(f"{port} ERR {type(e).__name__}")
print("saved", taken)
