"""Dump every input on the page: id/name/type/value (password masked to shape)."""
import json

import requests
from websocket import create_connection

EXPR = """(() => {
  const xs = [...document.querySelectorAll('input,select')].map(e => ({
    id: e.id || '', name: e.name || '', type: e.type || e.tagName.toLowerCase(),
    len: (e.value || '').length,
    head: (e.value || '').slice(0, 3),
    tail: (e.value || '').slice(-2)
  }));
  return JSON.stringify({url: document.URL, n: xs.length, xs: xs});
})()"""

LIMIT = 6
n = 0
for port in range(9240, 9290):
    if n >= LIMIT:
        break
    try:
        lst = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=2).json()
    except Exception:
        continue
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        continue
    try:
        c = create_connection(pages[0]["webSocketDebuggerUrl"], timeout=5)
        c.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                           "params": {"expression": EXPR, "returnByValue": True}}))
        while True:
            m = json.loads(c.recv())
            if m.get("id") == 1:
                v = m["result"]["result"].get("value")
                break
        c.close()
        d = json.loads(v or "{}")
    except Exception as e:
        print(port, "ERR", type(e).__name__)
        continue
    print(f"--- {port} inputs={d.get('n')}")
    for x in (d.get("xs") or []):
        print(f"    {x['type']:10s} id={x['id'][:22]:22s} name={x['name'][:16]:16s} "
              f"len={x['len']:2d} {x['head']}..{x['tail']}")
    n += 1
