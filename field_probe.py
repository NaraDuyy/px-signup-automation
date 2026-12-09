"""Read the username/password field values a window is holding (password masked)."""
import json
import re

import requests
from websocket import create_connection

EXPR = """(() => {
  const u = document.querySelector('#signup-username, input[name="username"], input[autocomplete="username"]');
  const p = document.querySelector('#signup-password, input[type="password"]');
  const out = {u: u ? u.value : null, plen: p ? p.value.length : 0,
               p_head: p ? p.value.slice(0, 3) : '', p_tail: p ? p.value.slice(-2) : ''};
  if (u && p && u.value) {
    const un = u.value.toLowerCase().replace(/[0-9_]/g, '');
    const pv = p.value.toLowerCase();
    out.share = un.length >= 3 && pv.includes(un) ? 'full' :
                (un.length >= 4 && pv.includes(un.slice(0, 4)) ? 'first4' : 'none');
  }
  return JSON.stringify(out);
})()"""

for port in range(9240, 9290):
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
                print(port, m["result"]["result"].get("value"))
                break
        c.close()
    except Exception as e:
        print(port, "ERR", type(e).__name__)
