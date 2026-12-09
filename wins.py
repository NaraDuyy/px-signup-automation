"""Classify every live window: blank / signup form / other."""
import json
import sys

import requests
from websocket import create_connection

EXPR = ("(() => {const u=document.URL;const f=document.querySelector("
        "'input[name=\\\"username\\\"],#signup-username,input#signup-username');"
        "return JSON.stringify({u:u,r:document.readyState,t:document.title,"
        "b:document.body?document.body.innerText.length:-1,form:!!f})})()")

lo, hi = (int(sys.argv[1]), int(sys.argv[2])) if len(sys.argv) > 3 else (9240, 9290)
blank = form = other = 0
rows = []
for port in range(lo, hi):
    try:
        lst = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=2).json()
    except Exception:
        continue
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        continue
    t = pages[0]
    try:
        c = create_connection(t["webSocketDebuggerUrl"], timeout=4)
        c.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                           "params": {"expression": EXPR, "returnByValue": True}}))
        v = "?"
        while True:
            m = json.loads(c.recv())
            if m.get("id") == 1:
                v = m["result"]["result"].get("value", "?")
                break
        c.close()
        d = json.loads(v) if v.startswith("{") else {}
    except Exception:
        d = {}
    u = d.get("u", "?")
    if u.startswith("about:blank"):
        blank += 1
    elif d.get("form"):
        form += 1
    else:
        other += 1
    rows.append((port, u[:60], d.get("b", -1), d.get("form", False)))

print(f"active={len(rows)} form={form} blank={blank} other={other}")
for r in rows[:6]:
    print("  ", r)
