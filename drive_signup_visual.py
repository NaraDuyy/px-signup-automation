"""Drive the real createaccount page in Chrome through the datacenter exit and
photograph what the user actually sees after pressing Continue.

Runs locally against a Chrome started with --remote-debugging-port and
--proxy-server pointing at the local proxy bridge. Fills birthday, username and
password, presses Continue, waits, and screenshots both the filled form and the
post-submit state. Nothing is uploaded anywhere; the screenshot is the evidence.
"""
import base64
import json
import random
import string
import sys
import time

import requests
import websocket

PORT = 9334
SHOT = r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch"


def targets():
    return requests.get(f"http://127.0.0.1:{PORT}/json", timeout=10,
                        proxies={"http": None, "https": None}).json()


class CDP:
    def __init__(self, ws_url):
        self.ws = websocket.create_connection(ws_url, timeout=45,
                                             suppress_origin=True)
        self.i = 0

    def cmd(self, method, **params):
        self.i += 1
        self.ws.send(json.dumps({"id": self.i, "method": method, "params": params}))
        t0 = time.time()
        while time.time() - t0 < 45:
            m = json.loads(self.ws.recv())
            if m.get("id") == self.i:
                return m.get("result", {})
        raise TimeoutError(method)

    def js(self, expr):
        r = self.cmd("Runtime.evaluate", expression=expr, returnByValue=True,
                     awaitPromise=True)
        return (r.get("result") or {}).get("value")

    def shot(self, name):
        r = self.cmd("Page.captureScreenshot", format="png")
        path = f"{SHOT}/{name}"
        with open(path, "wb") as f:
            f.write(base64.b64decode(r["data"]))
        print("shot", path)


t = next(x for x in targets() if x.get("type") == "page")
print("page:", t.get("url"))
c = CDP(t["webSocketDebuggerUrl"])
c.cmd("Page.enable")
c.cmd("Runtime.enable")

u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(11))
pw = "Aa1!" + u
print("username:", u)

# birthday via the three selects
c.js("""(() => {
  const sels = [...document.querySelectorAll('select')];
  const set = (el, v) => { if (!el) return false;
    el.value = v; el.dispatchEvent(new Event('input',{bubbles:true}));
    el.dispatchEvent(new Event('change',{bubbles:true})); return el.value === v; };
  const out = [];
  if (sels[0]) out.push(set(sels[0], '1'));
  if (sels[1]) out.push(set(sels[1], '1'));
  if (sels[2]) out.push(set(sels[2], '1991'));
  return JSON.stringify({n: sels.length, out});
})()""")

# username
c.js("""(() => {
  const el = document.querySelector('input[name=username], input#signup-username, input[type=text]');
  if (!el) return 'no-username-input';
  const d = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');
  d.set.call(el, %s);
  el.dispatchEvent(new Event('input', {bubbles:true}));
  el.dispatchEvent(new Event('change', {bubbles:true}));
  return el.value;
})()""" % json.dumps(u.replace("'", "")))

time.sleep(1)
c.shot("wiz_filled.png")
print("body_before:", str(c.js("document.body.innerText.slice(0,300)")).replace("\n", " | ")[:300])

# press Continue
c.js("""(() => {
  const b = [...document.querySelectorAll('button')].find(x => /continue|next|sign up|create/i.test(x.innerText||''));
  if (!b) return 'no-button';
  b.click(); return b.innerText;
})()""")
time.sleep(3)
c.shot("wiz_step2.png")
print("step2:", str(c.js("document.body.innerText.slice(0,400)")).replace("\n", " | ")[:400])

# password step if present
c.js("""(() => {
  const p = document.querySelector('input[type=password]');
  if (!p) return 'no-password';
  const d = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');
  d.set.call(p, %s);
  p.dispatchEvent(new Event('input',{bubbles:true}));
  p.dispatchEvent(new Event('change',{bubbles:true}));
  const b = [...document.querySelectorAll('button')].find(x => /continue|next|sign up|create/i.test(x.innerText||''));
  if (b) b.click();
  return 'submitted';
})()""" % json.dumps(pw))
time.sleep(8)
c.shot("wiz_after_submit.png")
print("after:", str(c.js("document.body.innerText.slice(0,600)")).replace("\n", " | ")[:600])
