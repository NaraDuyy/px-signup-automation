"""Dump the signup page DOM structure once, to learn how the v2 wizard builds its
birthday + username controls. Needs the interactive desktop, so run it through a
scheduled task like the cycle (WebView2 cannot start over SSH)."""
import json
import os
import pathlib
import re
import subprocess
import sys
import time

import requests
import websocket

HERE = pathlib.Path(__file__).parent
PY = sys.executable
PORT = 9225
URL = "https://www.roblox.com/createaccount"
CHROME_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
             "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")

_id = 0


def rpc(ws, method, params=None):
    global _id
    _id += 1
    ws.send(json.dumps({"id": _id, "method": method, "params": params or {}}))
    while True:
        msg = json.loads(ws.recv())
        if msg.get("id") == _id:
            return msg


def ev(ws, expr):
    r = rpc(ws, "Runtime.evaluate",
            {"expression": expr, "returnByValue": True, "awaitPromise": True})
    res = r.get("result", {}).get("result", {})
    return res.get("value")


DUMP = r"""
(() => {
  const out = {href: location.href, rs: document.readyState, inputs: [], dropdowns: [], buttons: []};
  document.querySelectorAll('input').forEach((el, i) => {
    out.inputs.push({i, id: el.id, name: el.name, type: el.type, ph: el.placeholder,
                     aria: el.getAttribute('aria-label'), cls: (el.className||'').slice(0,60),
                     vis: !!(el.offsetParent !== null)});
  });
  document.querySelectorAll('[id*=Dropdown],[id*=dropdown],[role=combobox],[role=listbox],[aria-haspopup]').forEach(el => {
    out.dropdowns.push({tag: el.tagName, id: el.id, role: el.getAttribute('role'),
                        aria: el.getAttribute('aria-label'),
                        txt: (el.innerText||'').trim().slice(0,40),
                        html: el.outerHTML.slice(0, 180)});
  });
  document.querySelectorAll('button').forEach(el => {
    const t = (el.innerText||'').trim();
    if (t) out.buttons.push({t: t.slice(0, 24), id: el.id, dis: el.disabled});
  });
  out.body = (document.body ? document.body.innerText : '').slice(0, 600);
  return JSON.stringify(out);
})()
"""


def main():
    profile = pathlib.Path(os.environ.get("TEMP", ".")) / "wv2_domdump"
    profile.mkdir(parents=True, exist_ok=True)
    env = os.environ.copy()
    env.update({"WV2_PROFILE": str(profile), "PYTHONNET_RUNTIME": "netfx",
                "PATH": r"C:\Windows\Microsoft.NET\Framework64\v4.0.30319;" + env.get("PATH", "")})
    env.pop("PYTHONPATH", None)
    env.pop("PYTHONHOME", None)
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=open(HERE / "domdump_host.log", "w"), stderr=subprocess.STDOUT,
                            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    try:
        for _ in range(90):
            time.sleep(1)
            try:
                if requests.get(f"http://127.0.0.1:{PORT}/json/version", timeout=3).status_code == 200:
                    break
            except Exception:
                pass
        else:
            print("host did not boot")
            return 2

        targets = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=5).json()
        page = next(t for t in targets if t.get("type") == "page")
        ws = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=30)
        rpc(ws, "Network.setUserAgentOverride", {"userAgent": CHROME_UA})
        ev(ws, f"location.href = '{URL}'; 'go'")

        data = None
        for _ in range(90):
            time.sleep(1)
            try:
                raw = ev(ws, DUMP)
                if raw:
                    data = json.loads(raw)
                    if data.get("inputs"):
                        break
            except Exception:
                pass
        (HERE / "dom_dump.json").write_text(json.dumps(data or {}, indent=2)[:200000], encoding="utf-8")
        print(f"dumped href={data.get('href') if data else None} inputs={len(data.get('inputs', [])) if data else 0}")
        return 0
    finally:
        try:
            host.terminate()
        except Exception:
            pass


if __name__ == "__main__":
    raise SystemExit(main())
