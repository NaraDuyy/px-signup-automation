"""hitest_run.py — drive the hitest.html collector through human_input and dump events."""
import ctypes
import json
import subprocess
import sys
import time
import urllib.request
from ctypes import wintypes

import websocket

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2")
sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2\w5")
import win32_input as w32
import human_input as hi

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
PROF = r"C:\Users\ADMIN\rbxwv2\hitest"
PORT = 9422
u = ctypes.windll.user32
E = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)


def find_chrome(title_part):
    out = []

    def cb(h, l):
        if u.IsWindowVisible(h):
            c = ctypes.create_unicode_buffer(128); u.GetClassNameW(h, c, 128)
            if c.value == "Chrome_WidgetWin_1":
                b = ctypes.create_unicode_buffer(256); u.GetWindowTextW(h, b, 256)
                r = wintypes.RECT(); u.GetWindowRect(h, ctypes.byref(r))
                if title_part in b.value and (r.right - r.left) > 1000:
                    out.append(h)
        return True

    u.EnumWindows(E(cb), 0)
    return out[0] if out else None


def main():
    subprocess.Popen([CHROME, f"--user-data-dir={PROF}", f"--remote-debugging-port={PORT}",
                      "--no-first-run", "--no-default-browser-check", "--window-size=1280,900",
                      "file:///C:/Users/ADMIN/rbxwv2/hitest.html"])
    ws = None
    t0 = time.time()
    while time.time() - t0 < 45:
        try:
            lst = json.loads(urllib.request.urlopen(f"http://127.0.0.1:{PORT}/json", timeout=3).read())
            pg = [x for x in lst if x.get("type") == "page" and "hitest" in (x.get("url") or "")]
            if pg:
                ws = websocket.create_connection(pg[0]["webSocketDebuggerUrl"], timeout=20)
                break
        except Exception:
            pass
        time.sleep(1)
    if ws is None:
        print("no page"); return
    ws.settimeout(5)
    n = 0

    def ev(expr):
        nonlocal n
        n += 1
        ws.send(json.dumps({"id": n, "method": "Runtime.evaluate",
                            "params": {"expression": expr, "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == n:
                r = (m.get("result", {}) or {}).get("result", {}) or {}
                return r.get("value")

    for _ in range(20):
        if ev("document.readyState") == "complete":
            break
        time.sleep(0.5)

    hwnd = None
    for _ in range(20):
        hwnd = find_chrome("hitest")
        if hwnd:
            break
        time.sleep(0.5)
    print("hwnd", hwnd)
    w32._HWND = hwnd
    w32._scale = 1.0
    u.SetForegroundWindow(hwnd)
    time.sleep(1.0)

    geo = json.loads(ev("JSON.stringify({sx:window.screenX,sy:window.screenY,ow:window.outerWidth,oh:window.outerHeight,iw:window.innerWidth,ih:window.innerHeight,dpr:window.devicePixelRatio})"))
    print("geo", geo)
    ox, oy = w32.client_origin()
    vx = geo["sx"] + (geo["ow"] - geo["iw"]) / 2.0
    vy = geo["sy"] + geo["oh"] - geo["ih"] - (geo["ow"] - geo["iw"]) / 2.0
    dx, dy = vx - ox, vy - oy
    print("client", ox, oy, "viewport", vx, vy, "delta", dx, dy)

    rects = json.loads(ev("JSON.stringify(['username','password'].map(id=>{const r=document.getElementById(id).getBoundingClientRect();return [r.x,r.y,r.width,r.height]}))"))
    print("rects", rects)

    ux, uy, uw, uh = rects[0]
    hi.click_at(ux + uw / 2 + dx, uy + uh / 2 + dy)
    time.sleep(0.6)
    hi.type_human("NekoChan_2087", style="normal", p_typo=0.12, initial_pause=(0.5, 1.5))
    time.sleep(0.8)

    px, py, pw, ph = rects[1]
    hi.click_at(px + pw / 2 + dx, py + ph / 2 + dy)
    time.sleep(0.6)
    hi.type_human("SunnyBiscuit99", style="password", p_typo=0.08, initial_pause=(0.5, 1.5))
    time.sleep(1.0)

    print("values", ev("JSON.stringify({u:document.getElementById('username').value,plen:document.getElementById('password').value.length})"))
    print("pointermoves", ev("window.__pm"))
    raw = ev("JSON.stringify(window.__ev)")
    with open(r"C:\Users\ADMIN\rbxwv2\logs\hitest_ev.json", "w", encoding="utf-8") as f:
        f.write(raw or "[]")
    print("events saved", len(json.loads(raw or "[]")))
    ws.close()


if __name__ == "__main__":
    main()
