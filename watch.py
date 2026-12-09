"""Poll one window and print every change to its inputs' values."""
import json
import sys
import time

import requests
from websocket import create_connection

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 9240
SECS = int(sys.argv[2]) if len(sys.argv) > 2 else 120
EXPR = """(() => JSON.stringify([...document.querySelectorAll('input,select')].map(e => ({
  id: e.id || '', ty: e.type || e.tagName.toLowerCase(),
  len: (e.value || '').length, head: (e.value || '').slice(0,3),
  tail: (e.value || '').slice(-2), act: e === document.activeElement
}))))()"""

prev = None
t_end = time.time() + SECS
while time.time() < t_end:
    try:
        lst = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=2).json()
        pages = [t for t in lst if t.get("type") == "page"]
        c = create_connection(pages[0]["webSocketDebuggerUrl"], timeout=4)
        c.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                           "params": {"expression": EXPR, "returnByValue": True}}))
        while True:
            m = json.loads(c.recv())
            if m.get("id") == 1:
                v = m["result"]["result"].get("value")
                break
        c.close()
        if v != prev:
            print(time.strftime("%H:%M:%S"), v)
            prev = v
    except Exception as e:
        print(time.strftime("%H:%M:%S"), "ERR", type(e).__name__)
    time.sleep(2)
