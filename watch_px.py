"""Sample the live CDP windows and look for a PerimeterX / 'hold the button'
challenge in the actual DOM, which the driver logs never capture."""
import json
import sys
import time

import requests
import websocket

PORTS = list(range(9240, 9254))

JS = r"""(() => {
  const t = (document.body ? document.body.innerText : '') || '';
  const low = t.toLowerCase();
  const hits = [];
  ['hold', 'verify you are human', 'press and hold', 'are you a human',
   'checking your browser', 'px-captcha'].forEach(k => {
    if (low.indexOf(k) !== -1) hits.push(k);
  });
  const nodes = [];
  document.querySelectorAll('iframe,div,section').forEach(e => {
    const id = (e.id || '') + ' ' + (e.className && e.className.toString
      ? e.className.toString() : '');
    if (/px|captcha|challenge|human/i.test(id)) {
      nodes.push((e.tagName + '#' + (e.id || '') + '.' +
                  String(e.className || '').slice(0, 24)).slice(0, 60));
    }
  });
  const iframes = Array.from(document.querySelectorAll('iframe'))
    .map(f => (f.src || 'about:blank').slice(0, 60));
  return JSON.stringify({
    url: location.href.slice(0, 70),
    title: document.title.slice(0, 50),
    textHits: hits,
    nodeHits: nodes.slice(0, 4),
    iframes: iframes.slice(0, 2),
    textLen: t.length,
    snippet: t.replace(/\s+/g, ' ').slice(0, 110)
  });
})()"""


def evaljs(port, expr):
    lst = requests.get("http://127.0.0.1:%d/json/list" % port, timeout=3).json()
    pg = next((x for x in lst if x.get("type") == "page"), None)
    if not pg:
        return None
    ws = websocket.create_connection(pg["webSocketDebuggerUrl"], timeout=6)
    try:
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                            "params": {"expression": expr, "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                return m.get("result", {}).get("result", {}).get("value")
    finally:
        ws.close()


deadline = time.time() + float(sys.argv[1] if len(sys.argv) > 1 else 240)
hits, samples = 0, 0
seen = set()
while time.time() < deadline:
    for port in PORTS:
        try:
            val = evaljs(port, JS)
        except Exception:
            continue
        if not val:
            continue
        d = json.loads(val)
        samples += 1
        interesting = d["textHits"] or d["nodeHits"]
        key = (port, tuple(d["textHits"]), tuple(d["nodeHits"]))
        if interesting and key not in seen:
            seen.add(key)
            hits += 1
            print("[HIT] port=%d %s" % (port, json.dumps(d)[:340]), flush=True)
        elif samples % 40 == 0:
            print("[sample] port=%d url=%s hits=%s snippet=%r"
                  % (port, d["url"][:40], d["textHits"], d["snippet"][:60]),
                  flush=True)
    time.sleep(2)
print("=== done: %d samples, %d challenge sightings ===" % (samples, hits))
