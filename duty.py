"""Sample every window's state for N seconds: what fraction actually sits on the form."""
import json
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import requests
from websocket import create_connection

lo, hi = 9240, 9292
SECS = int(sys.argv[1]) if len(sys.argv) > 1 else 60
FORM = "(() => { const u = document.getElementById('signup-username'); return u ? 1 : 0; })()"


def state(port):
    try:
        lst = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=5).json()
    except Exception as exc:
        return "dead" if "refused" in str(exc).lower() else "timeout"
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        return "dead"
    u = pages[0].get("url", "")
    if u.startswith("chrome-error"):
        return "error"
    if u in ("about:blank", ""):
        return "blank"
    if "/createaccount" not in u:
        return "elsewhere"
    for _ in range(2):
        try:
            c = create_connection(pages[0]["webSocketDebuggerUrl"], timeout=6)
            c.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                               "params": {"expression": FORM, "returnByValue": True}}))
            m = json.loads(c.recv())
            c.close()
            return "form" if m["result"]["result"].get("value") == 1 else "noform"
        except Exception:
            time.sleep(0.3)
    return "nostate"


rows = []
t_end = time.time() + SECS
with ThreadPoolExecutor(max_workers=16) as pool:
    while time.time() < t_end:
        counts = {}
        for s in pool.map(state, range(lo, hi)):
            counts[s] = counts.get(s, 0) + 1
        rows.append(counts)
        print(time.strftime("%H:%M:%S"), " ".join(f"{k}={v}" for k, v in sorted(counts.items())), flush=True)
        time.sleep(8)

n = len(rows)
if n:
    print("--- averages over", n, "samples")
    for k in sorted({k for r in rows for k in r}):
        vals = [r.get(k, 0) for r in rows]
        print(f"  {k:10s} avg={sum(vals)/n:5.1f} min={min(vals)} max={max(vals)}")
