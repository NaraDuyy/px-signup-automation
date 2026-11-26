"""Serialized OS-click server ("click broker").

Many WebView2 windows can run at once, but the OS click path must not be driven
concurrently (focus + coordinates are process-global).  Windows POST /click with
{port, x, y}; this daemon focuses the right host window and performs the click
on a single worker, so the click stream is busy but never contended.

    GET /stats -> {"clicks":N,"busy_ms":M,"queue":Q,"util":0.0-1.0}

Run:  python clickd.py [--port 9310]
"""
import argparse
import json
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import win32_input as w32

PORT = 9310
LOCK = threading.Lock()
STATS = {"clicks": 0, "busy_ms": 0.0, "started": time.time(), "queue": 0, "errors": 0}


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *a):
        pass

    def _json(self, obj, code=200):
        body = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path.startswith("/stats"):
            with LOCK:
                s = dict(STATS)
            elapsed = max(1e-6, time.time() - s["started"])
            s["util"] = round(s["busy_ms"] / (elapsed * 1000.0), 3)
            s["elapsed_s"] = round(elapsed, 1)
            return self._json(s)
        if self.path.startswith("/ping"):
            return self._json({"ok": True})
        self._json({"error": "not found"}, 404)

    def do_POST(self):
        if not self.path.startswith("/click"):
            return self._json({"error": "not found"}, 404)
        try:
            n = int(self.headers.get("Content-Length", "0"))
            req = json.loads(self.rfile.read(n) or b"{}")
        except Exception:
            STATS["errors"] += 1
            return self._json({"error": "bad json"}, 400)

        with LOCK:
            STATS["queue"] += 1
        t0 = time.time()
        ok = False
        try:
            title = f"Roblox Signup (WebView2 host) :{int(req.get('port', 0))}"
            with LOCK:
                ok = bool(w32.find_host_window(title) and w32.focus())
            if ok:
                with LOCK:
                    w32.click_at(int(req["x"]), int(req["y"]))
        except Exception:
            STATS["errors"] += 1
            ok = False
        finally:
            ms = (time.time() - t0) * 1000.0
            with LOCK:
                STATS["busy_ms"] += ms
                STATS["clicks"] += 1
                STATS["queue"] = max(0, STATS["queue"] - 1)
        self._json({"ok": ok, "ms": round(ms, 1)})


def main():
    global PORT
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=9310)
    a = ap.parse_args()
    PORT = a.port
    srv = ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    print(f"clickd listening on 127.0.0.1:{PORT}", flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
