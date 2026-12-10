"""Push the classic form through with the native value setter so React registers
the birthday, then press Sign Up and photograph the real outcome."""
import base64
import json
import random
import string
import time

import requests
import websocket

PORT = 9334
SHOT = r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch"
t = next(x for x in requests.get(f"http://127.0.0.1:{PORT}/json", timeout=10,
                                 proxies={"http": None, "https": None}).json()
         if x.get("type") == "page")
ws = websocket.create_connection(t["webSocketDebuggerUrl"], timeout=45, suppress_origin=True)
_i = [0]


def cmd(method, **params):
    _i[0] += 1
    ws.send(json.dumps({"id": _i[0], "method": method, "params": params}))
    t0 = time.time()
    while time.time() - t0 < 45:
        m = json.loads(ws.recv())
        if m.get("id") == _i[0]:
            return m.get("result", {})
    raise TimeoutError(method)


def js(expr):
    return (cmd("Runtime.evaluate", expression=expr, returnByValue=True,
                awaitPromise=True).get("result") or {}).get("value")


def shot(name):
    d = cmd("Page.captureScreenshot", format="png")["data"]
    p = f"{SHOT}/{name}"
    open(p, "wb").write(base64.b64decode(d))
    print("shot", p)


cmd("Page.enable")
cmd("Runtime.enable")

u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(11))
pw = "Aa1!" + u
print("creds:", u)

print("set:", js("""(() => {
  const selSet = Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype, 'value').set;
  const inpSet = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set;
  const fire = (el) => { el.dispatchEvent(new Event('input',{bubbles:true}));
                         el.dispatchEvent(new Event('change',{bubbles:true})); };
  const m = document.querySelector('select[name=birthdayMonth]');
  const d = document.querySelector('select[name=birthdayDay]');
  const y = document.querySelector('select[name=birthdayYear]');
  if (m) { selSet.call(m,'Jan'); fire(m); }
  if (d) { selSet.call(d,'01'); fire(d); }
  if (y) { selSet.call(y,'1991'); fire(y); }
  const un = document.querySelector('input[name=username]') || document.querySelector('input[type=text]');
  const pwd = document.querySelector('input[type=password]');
  if (un) { inpSet.call(un, %s); fire(un); }
  if (pwd) { inpSet.call(pwd, %s); fire(pwd); }
  return JSON.stringify({m:m&&m.value, d:d&&d.value, y:y&&y.value, u:un&&un.value.length, p:pwd&&pwd.value.length});
})()""" % (json.dumps(u), json.dumps(pw))))

time.sleep(1)
print("inline_error_now:", js("""(() => { const el=[...document.querySelectorAll('*')].find(x =>
  x.children.length===0 && /must be set|required|invalid/i.test(x.textContent||''));
  return el ? el.textContent.trim().slice(0,80) : 'none'; })()"""))
shot("classic2_filled.png")

print("click:", js("""(() => { const b=[...document.querySelectorAll('button')].find(x =>
  /^\\s*sign up\\s*$/i.test(x.innerText||'')); if (!b) return 'no-button';
  b.click(); return 'clicked'; })()"""))
time.sleep(12)
shot("classic2_after_signup.png")
print("err_hits:", js("""(() => { const t=(document.body.innerText||'').toLowerCase(); const h=[];
  ['unknown error','something went wrong','try again','too many','challenge','verify','rate']
   .forEach(k=>{ if(t.includes(k)) h.push(k); }); return h.join(',') || 'none'; })()"""))
print("body_head:", str(js("(document.body.innerText||'').slice(0,300)")).replace("\n", " | ")[:300])
