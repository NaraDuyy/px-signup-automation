"""Do live windows hold a PX token (_px3/pxcts) before they submit?

If the cookie is missing the captcha call answers 403 no matter which exit
served the page, which would look exactly like a "pool" problem.
"""
import json
import sys
from concurrent.futures import ThreadPoolExecutor

import requests
from websocket import create_connection

HOSTS = ["100.78.45.10", "100.115.116.16"]
BASE, LAST = 9240, 9292
EXPR = """(() => {
  const c = document.cookie || '';
  return JSON.stringify({
    px3: /(?:^|; )_px3=/.test(c), px2: /(?:^|; )_px2=/.test(c),
    pxcts: /(?:^|; )pxcts=/.test(c),
    n: (c.match(/=/g) || []).length,
    href: location.href.slice(0, 60),
    inputs: document.querySelectorAll('input').length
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
        ws = create_connection(page["webSocketDebuggerUrl"], timeout=6)
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                            "params": {"expression": EXPR, "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                ws.close()
                return json.loads(m["result"]["result"]["value"])
    except Exception:
        return None
    return None


def main():
    host = sys.argv[1]
    if host in HOSTS:
        pass
    rows = []
    with ThreadPoolExecutor(max_workers=16) as pool:
        for r in pool.map(probe, range(BASE, LAST + 1)):
            if r:
                rows.append(r)
    on_form = [r for r in rows if "createaccount" in r.get("href", "")]
    print(f"host={host} live={len(rows)} on_createaccount={len(on_form)}")
    px = sum(1 for r in on_form if r["px3"])
    print(f"  _px3 present: {px}/{len(on_form)}   pxcts: {sum(1 for r in on_form if r['pxcts'])}/{len(on_form)}"
          f"   px2: {sum(1 for r in on_form if r['px2'])}/{len(on_form)}")
    no_px = [r for r in on_form if not r["px3"]]
    for r in no_px[:4]:
        print(f"   no _px3: inputs={r['inputs']} {r['href']}")


main()
