"""Per-window CDP health: JS heap, DOM size, layout/paint counts, page readyState.
Read-only -- safe to run against live production windows."""
import json

import requests
import websocket

PORTS = list(range(9240, 9254))

JS = r"""(() => {
  const nav = performance.getEntriesByType('navigation')[0] || {};
  const res = performance.getEntriesByType('resource');
  let bytes = 0;
  res.forEach(r => { bytes += (r.transferSize || 0); });
  return JSON.stringify({
    url: location.href.slice(0, 55),
    ready: document.readyState,
    nodes: document.querySelectorAll('*').length,
    scripts: document.querySelectorAll('script').length,
    imgs: document.querySelectorAll('img').length,
    res_count: res.length,
    res_kb: Math.round(bytes / 1024),
    dcl_ms: Math.round(nav.domContentLoadedEventEnd || 0),
    load_ms: Math.round(nav.loadEventEnd || 0),
    tls_ms: Math.round(nav.connectEnd ? nav.connectEnd - nav.secureConnectionStart : 0),
    resp_ms: Math.round(nav.responseEnd ? nav.responseEnd - nav.requestStart : 0),
    heap_mb: performance.memory ?
      Math.round(performance.memory.usedJSHeapSize / 1048576) : null,
    heap_limit_mb: performance.memory ?
      Math.round(performance.memory.jsHeapSizeLimit / 1048576) : null
  });
})()"""


def evaljs(port, expr):
    lst = requests.get("http://127.0.0.1:%d/json/list" % port, timeout=3).json()
    pg = next((x for x in lst if x.get("type") == "page"), None)
    if not pg:
        return None
    ws = websocket.create_connection(pg["webSocketDebuggerUrl"], timeout=8)
    try:
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                            "params": {"expression": expr, "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                return m.get("result", {}).get("result", {}).get("value")
    finally:
        ws.close()


rows = []
for port in PORTS:
    try:
        val = evaljs(port, JS)
    except Exception:
        continue
    if not val:
        continue
    d = json.loads(val)
    d["port"] = port
    rows.append(d)

print("windows:", len(rows))
for d in rows:
    print("  %d heap=%s/%sMB nodes=%d res=%d/%dKB dcl=%dms load=%dms tls=%dms resp=%dms %s"
          % (d["port"], d["heap_mb"], d["heap_limit_mb"], d["nodes"], d["res_count"],
             d["res_kb"], d["dcl_ms"], d["load_ms"], d["tls_ms"], d["resp_ms"],
             d["url"][:38]))
if rows:
    def avg(k):
        v = [d[k] for d in rows if isinstance(d.get(k), (int, float))]
        return round(sum(v) / len(v), 1) if v else 0
    print("AVG heap=%sMB nodes=%s res=%sKB dcl=%sms load=%sms tls=%sms resp=%sms"
          % (avg("heap_mb"), avg("nodes"), avg("res_kb"), avg("dcl_ms"),
             avg("load_ms"), avg("tls_ms"), avg("resp_ms")))
