"""A/B test: the production Windows driver, but with a software (SwiftShader)
rasterizer instead of hardware ANGLE/D3D11. Same host code, same proxy path,
same driver, same input mode -- only the GPU implementation changes.

If the pass rate collapses toward 0 the rasterizer is the gate; if it stays
near the production ~50% the GPU is a red herring.
"""
import json
import os
import pathlib
import random
import re
import subprocess
import sys
import time

import requests

HERE = pathlib.Path(r"C:\px-signup")
PY = sys.executable
ATTEMPTS = int(os.environ.get("SW_ATTEMPTS", "5"))
BASE_PORT = 9270
EXTRA = os.environ.get("SW_EXTRA",
                       "--use-angle=swiftshader --enable-unsafe-swiftshader")

proxies = [l.strip() for l in (HERE / "proxy.txt").read_text().splitlines()
           if l.strip() and not l.startswith("#")]
if not proxies:
    print("no proxies")
    raise SystemExit(1)


def cdp_alive(port):
    try:
        return requests.get("http://127.0.0.1:%d/json/version" % port, timeout=2).ok
    except Exception:
        return False


def gl_renderer(port):
    try:
        lst = requests.get("http://127.0.0.1:%d/json/list" % port, timeout=4).json()
        pg = next(x for x in lst if x.get("type") == "page")
        import websocket
        ws = websocket.create_connection(pg["webSocketDebuggerUrl"], timeout=10)
        js = ("(() => { const c = document.createElement('canvas').getContext('webgl');"
              " if (!c) return 'no-ctx'; const d = c.getExtension('WEBGL_debug_renderer_info');"
              " return d ? c.getParameter(d.UNMASKED_RENDERER_WEBGL) : 'no-ext'; })()")
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                            "params": {"expression": js, "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                ws.close()
                return m.get("result", {}).get("result", {}).get("value")
    except Exception as e:
        return "probe-err:" + type(e).__name__


results = []
for i in range(ATTEMPTS):
    port = BASE_PORT + i
    proxy = proxies[i % len(proxies)]
    profile = HERE / ("wv2_sw_%d" % i)
    env = dict(os.environ)
    env.update({"WV2_PROFILE": str(profile), "WV2_PORT": str(port),
                "WV2_PROXY": proxy, "WV2_EXTRA_ARGS": EXTRA})
    env.pop("STEALTH_CDP", None)
    hlog = open(HERE / ("sw_%d_host.log" % i), "w")
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=hlog, stderr=subprocess.STDOUT,
                            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    kind = "host_gone"
    try:
        for _ in range(60):
            time.sleep(1)
            if cdp_alive(port):
                break
        else:
            raise RuntimeError("no cdp")
        rend = gl_renderer(port)
        print("[%d] port=%d renderer=%s" % (i, port, str(rend)[:70]), flush=True)
        denv = dict(os.environ)
        denv.update({"WV2_PORT": str(port), "WV2_PROXY": proxy,
                     "STEALTH_CDP": "1", "STEALTH_SEED": str(random.randint(1, 10**9)),
                     "PX_NO_MINT": "1"})
        with open(HERE / ("sw_%d_drv.log" % i), "w") as fh:
            subprocess.run([PY, "-u", "stealth_driver.py"], cwd=str(HERE),
                           stdout=fh, stderr=subprocess.STDOUT, timeout=900, env=denv)
        txt = (HERE / ("sw_%d_drv.log" % i)).read_text(encoding="utf-8", errors="replace")
        if "saved" in txt and "to created.txt" in txt:
            kind = "created"
        elif "refusal" in txt:
            kind = "refused"
        elif "no answer" in txt:
            kind = "no_answer"
        else:
            kind = "other"
        m = re.search(r"saved (\S+) to created\.txt", txt)
        print("[%d] %s %s" % (i, kind, m.group(1) if m else ""), flush=True)
    except Exception as e:
        print("[%d] error %s" % (i, type(e).__name__), flush=True)
    finally:
        results.append(kind)
        try:
            host.kill()
        except Exception:
            pass
        hlog.close()
        time.sleep(2)

print("=== SWIFTSHADER WINDOWS: %d/%d created (%s) ==="
      % (results.count("created"), ATTEMPTS, ",".join(results)))
