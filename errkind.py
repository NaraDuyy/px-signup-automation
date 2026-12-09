"""Classify what each live window is actually showing right now."""
import json
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import requests
from websocket import create_connection

LO, HI = 9240, 9292
EXPR = """(() => {
  const t = ((document.body && document.body.innerText) || '').toLowerCase();
  const ifr = Array.from(document.querySelectorAll('iframe')).filter(f => {
    const r = f.getBoundingClientRect();
    return r.width > 10 && r.height > 10;
  }).map(f => (f.src||'') + ' ' + (f.title||'')).join(' ').toLowerCase();
  return JSON.stringify({
    unknown: t.indexOf('unknown error occurred') >= 0,
    puzzle: /arkose|captcha|funcaptcha|start puzzle|solve this challenge/.test(t + ' ' + ifr),
    hold: /press (and|&) hold|hold the button|verify you are human/.test(t),
    rate: /too many attempts|rate limit|try again later|slow down/.test(t),
    taken: /username is (already )?taken|already in use/.test(t),
    pwd: /password shouldn.t|weak password/.test(t),
    bday: /birthday/.test(t),
    signup_btn: /sign ?up/.test(t),
    form: !!document.getElementById('signup-username'),
    head: ((document.body && document.body.innerText) || '').replace(/\\s+/g,' ').slice(0,90)
  });
})()"""


def probe(port):
    try:
        lst = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=5).json()
    except Exception:
        return {"state": "dead"}
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        return {"state": "dead"}
    u = pages[0].get("url", "")
    if u.startswith("chrome-error"):
        return {"state": "chrome_error"}
    if u in ("about:blank", ""):
        return {"state": "blank"}
    try:
        c = create_connection(pages[0]["webSocketDebuggerUrl"], timeout=6)
        c.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                           "params": {"expression": EXPR, "returnByValue": True}}))
        m = json.loads(c.recv())
        c.close()
        d = json.loads(m["result"]["result"]["value"])
        d["state"] = "page"
        return d
    except Exception:
        return {"state": "nostate"}


with ThreadPoolExecutor(max_workers=16) as pool:
    rows = list(pool.map(probe, range(LO, HI)))

import collections

c = collections.Counter()
for r in rows:
    if r["state"] != "page":
        c[r["state"]] += 1
        continue
    tags = [k for k in ("unknown", "puzzle", "hold", "rate", "taken", "pwd") if r.get(k)]
    c["page:" + (",".join(tags) if tags else ("form" if r.get("form") else "plain"))] += 1

print("sampled", len(rows), "ports at", time.strftime("%H:%M:%S"))
for k, v in c.most_common():
    print(f"  {k:28s} {v}")
heads = [r.get("head") for r in rows if r.get("state") == "page" and r.get("head")][:4]
for h in heads:
    print("  text:", h)
