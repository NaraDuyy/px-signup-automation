"""Per-window identity as the page sees it: does each attempt look different?"""
import collections
import json
import sys
from concurrent.futures import ThreadPoolExecutor

import requests
from websocket import create_connection

BASE, LAST = 9240, 9292
EXPR = """(async () => {
  let hi = null;
  try {
    const d = navigator.userAgentData;
    if (d && d.getHighEntropyValues) {
      const v = await d.getHighEntropyValues(['fullVersionList','platformVersion']);
      hi = (v.fullVersionList || []).map(b => b.brand + '/' + b.version).join(',');
    }
  } catch (e) { hi = 'err'; }
  return JSON.stringify({
    ua: (navigator.userAgent || '').replace(/^.*Chrome\\//, 'Chrome/').slice(0, 40),
    tz: Intl.DateTimeFormat().resolvedOptions().timeZone,
    plat: navigator.platform,
    cores: navigator.hardwareConcurrency,
    mem: navigator.deviceMemory || 0,
    wd: navigator.webdriver,
    scr: screen.width + 'x' + screen.height,
    ch: hi
  });
})()"""


def probe(port):
    try:
        tabs = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=4).json()
    except Exception:
        return None
    page = next((t for t in tabs if t.get("type") == "page"), None)
    if not page:
        return None
    try:
        ws = create_connection(page["webSocketDebuggerUrl"], timeout=8)
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                            "params": {"expression": EXPR, "awaitPromise": True,
                                       "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                ws.close()
                return json.loads(m["result"]["result"]["value"])
    except Exception:
        return None
    return None


rows = []
with ThreadPoolExecutor(max_workers=16) as pool:
    for r in pool.map(probe, range(BASE, LAST + 1)):
        if r:
            rows.append(r)

print(f"live={len(rows)}")
for key in ("ua", "tz", "plat", "cores", "mem", "scr", "wd", "ch"):
    c = collections.Counter(str(r.get(key)) for r in rows)
    print(f"  {key:5s} distinct={len(c)}  {dict(c.most_common(4))}")
