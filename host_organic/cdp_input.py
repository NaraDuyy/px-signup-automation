"""cdp_input.py — CDP transport that replays human_input's behaviour plans.

Same statistical model as human_input (dwell/flight/rollover/shift physics/
pauses/typos + Bezier pointer), but every event is sent through the DevTools
protocol (Input.dispatchKeyEvent / Input.dispatchMouseEvent) so the page does
not need OS focus.
"""
import base64
import ctypes
import json
import math
import random
import sys
import time
import urllib.request

import websocket

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2")
import human_input as hi  # noqa: E402

SHIFT = 0x10
VK_BACK = 0x08
VK_TAB = 0x09
VK_RETURN = 0x0D

_PUNCT = {
    0xBD: ("Minus", "-", "_"), 0xBB: ("Equal", "=", "+"),
    0xDB: ("BracketLeft", "[", "{"), 0xDD: ("BracketRight", "]", "}"),
    0xDC: ("Backslash", "\\", "|"), 0xBA: ("Semicolon", ";", ":"),
    0xDE: ("Quote", "'", '"'), 0xBC: ("Comma", ",", "<"),
    0xBE: ("Period", ".", ">"), 0xBF: ("Slash", "/", "?"),
    0xC0: ("Backquote", "`", "~"),
}
_SHIFT_DIGIT = {"1": "!", "2": "@", "3": "#", "4": "$", "5": "%",
                "6": "^", "7": "&", "8": "*", "9": "(", "0": ")"}

_mapvk = ctypes.windll.user32.MapVirtualKeyW


def _key_for_vk(vk, shifted):
    """KeyboardEvent.key + .code for a Windows VK (letters/digits/punct)."""
    if 0x41 <= vk <= 0x5A:                      # A-Z
        base = chr(vk).lower()
        return (base.upper() if shifted else base), "Key" + chr(vk)
    if 0x30 <= vk <= 0x39:                      # 0-9
        d = chr(vk)
        return (_SHIFT_DIGIT[d] if shifted else d), "Digit" + d
    if vk in _PUNCT:
        code, u, s = _PUNCT[vk]
        return (s if shifted else u), code
    if vk == 0x20:
        return " ", "Space"
    if vk == VK_BACK:
        return "Backspace", "Backspace"
    if vk == VK_TAB:
        return "Tab", "Tab"
    if vk == VK_RETURN:
        return "Enter", "Enter"
    return None, None


class CDP:
    """Thin websocket client for one page target."""

    def __init__(self, port, match=None, timeout=20):
        self.port = port
        self.n = 0
        self.ws = None
        t0 = time.time()
        while time.time() - t0 < timeout:
            try:
                raw = urllib.request.urlopen(
                    f"http://127.0.0.1:{port}/json", timeout=3).read()
                lst = json.loads(raw)
                pages = [x for x in lst if x.get("type") == "page"]
                if match:
                    m = [x for x in pages if match in (x.get("url") or "")]
                    pages = m or pages
                if pages:
                    self.ws = websocket.create_connection(
                        pages[0]["webSocketDebuggerUrl"], timeout=120,
                        suppress_origin=True)
                    break
            except Exception:
                pass
            time.sleep(0.5)
        if self.ws is None:
            raise RuntimeError(f"no CDP page target on {port}")

    def send(self, method, **params):
        self.n += 1
        i = self.n
        self.ws.send(json.dumps({"id": i, "method": method, "params": params}))
        while True:
            m = json.loads(self.ws.recv())
            if m.get("id") == i:
                if "error" in m:
                    raise RuntimeError(f"{method}: {m['error']}")
                return m.get("result") or {}

    def ev(self, expr):
        r = self.send("Runtime.evaluate", expression=expr, returnByValue=True)
        return ((r.get("result") or {}).get("value"))

    def url(self):
        try:
            raw = urllib.request.urlopen(
                f"http://127.0.0.1:{self.port}/json", timeout=3).read()
            lst = json.loads(raw)
            pg = [x for x in lst if x.get("type") == "page"]
            return pg[0].get("url") if pg else ""
        except Exception:
            return ""

    def shot(self, path):
        r = self.send("Page.captureScreenshot", format="png")
        with open(path, "wb") as f:
            f.write(base64.b64decode(r["data"]))


class CDPInput:
    def __init__(self, port, match=None, timeout=40):
        self.cdp = CDP(port, match, timeout)
        self.shift = False
        self.px = 0.0
        self.py = 0.0
        try:
            self.cdp.send("Emulation.setFocusEmulationEnabled", enabled=True)
        except Exception as e:
            print("focus emu failed:", e, flush=True)

    # ------------------------------------------------------------ keyboard
    def key_event(self, down, vk):
        typ = "keyDown" if down else "keyUp"
        if vk == SHIFT:
            self.cdp.send("Input.dispatchKeyEvent", type=typ,
                          modifiers=8 if down else 0,
                          key="Shift", code="ShiftLeft",
                          windowsVirtualKeyCode=16, nativeVirtualKeyCode=16,
                          location=1)
            self.shift = bool(down)
            return
        shifted = self.shift
        key, code = _key_for_vk(vk, shifted)
        params = dict(type=typ, modifiers=8 if shifted else 0,
                      key=key or "", code=code or "",
                      windowsVirtualKeyCode=vk, nativeVirtualKeyCode=vk,
                      location=0)
        if down and key is not None and len(key) == 1 and vk != VK_BACK:
            params["text"] = key
            params["unmodifiedText"] = key
            params["type"] = "keyDown"
        elif not down:
            params["type"] = "keyUp"
        else:
            params["type"] = "rawKeyDown"
        self.cdp.send("Input.dispatchKeyEvent", **params)

    def type_human(self, text, style="normal", p_typo=0.0, max_typos=2,
                   initial_pause=(0.35, 1.1), p_roll=0.28):
        acts = hi._plan_actions(text, p_typo=p_typo, max_typos=max_typos)
        acts = hi._add_pauses(acts, style=style)
        if initial_pause:
            acts = [("pause", random.uniform(*initial_pause))] + acts
        ev = hi._schedule(acts, style=style, p_roll=p_roll)
        t0 = time.perf_counter()
        for te, down, vk in ev:
            w = t0 + te - time.perf_counter()
            if w > 0:
                time.sleep(w)
            self.key_event(down, vk)
        tail = t0 + ev[-1][0] - time.perf_counter() if ev else 0
        if tail > 0:
            time.sleep(tail)
        return acts

    def press_key(self, vk, hold=None):
        d = hold if hold is not None else hi._lognorm(95, 0.22) / 1000.0
        self.key_event(True, vk)
        time.sleep(d)
        self.key_event(False, vk)

    # --------------------------------------------------------------- mouse
    def _mm(self, x, y):
        self.cdp.send("Input.dispatchMouseEvent", type="mouseMoved",
                      x=float(x), y=float(y), button="none", buttons=0)

    def move_to(self, tx, ty, dur=None, curve=True):
        sx, sy = self.px, self.py
        dist = math.hypot(tx - sx, ty - sy)
        if dist < 2:
            self.px, self.py = tx, ty
            return
        if dur is None:
            dur = min(0.95, max(0.16, 0.085 + dist * 0.00042)) * random.uniform(0.85, 1.18)
        mx, my = (sx + tx) / 2.0, (sy + ty) / 2.0
        if curve and dist > 40:
            bow = random.gauss(0, dist * 0.16)
            bow = max(-0.28 * dist, min(0.28 * dist, bow))
            nx_, ny_ = -(ty - sy) / dist, (tx - sx) / dist
            cx_, cy_ = mx + nx_ * bow, my + ny_ * bow
        else:
            cx_, cy_ = mx, my
        steps = max(10, int(dur / 0.012))
        prev = None
        for i in range(1, steps + 1):
            s = i / float(steps)
            e = s * s * s * (10 - 15 * s + 6 * s * s)
            bx = (1 - e) ** 2 * sx + 2 * (1 - e) * e * cx_ + e * e * tx
            by = (1 - e) ** 2 * sy + 2 * (1 - e) * e * cy_ + e * e * ty
            jx = bx + random.gauss(0, 0.9 if i < steps else 0)
            jy = by + random.gauss(0, 0.9 if i < steps else 0)
            px, py = round(jx, 1), round(jy, 1)
            if (px, py) != prev:
                self._mm(px, py)
                prev = (px, py)
                self.px, self.py = px, py
            time.sleep(max(0.0, dur / steps + random.uniform(-0.003, 0.004)))
        if random.random() < 0.18 and dist > 80:
            dxn, dyn = (tx - sx) / dist, (ty - sy) / dist
            ox = tx + dxn * random.uniform(3, 9)
            oy = ty + dyn * random.uniform(3, 9)
            self._mm(ox, oy)
            self.px, self.py = ox, oy
            time.sleep(random.uniform(0.05, 0.12))
        self._mm(tx, ty)
        self.px, self.py = tx, ty
        for _ in range(random.randint(1, 3)):
            self._mm(tx + random.randint(-2, 2), ty + random.randint(-2, 2))
            time.sleep(random.uniform(0.012, 0.035))
        self._mm(tx, ty)
        self.px, self.py = tx, ty
        time.sleep(random.uniform(0.06, 0.15))

    def click_at(self, x, y):
        self.move_to(x, y)
        time.sleep(random.uniform(0.05, 0.18))
        self.cdp.send("Input.dispatchMouseEvent", type="mousePressed",
                      x=float(x), y=float(y), button="left", buttons=1, clickCount=1)
        time.sleep(random.uniform(0.06, 0.14))
        self.cdp.send("Input.dispatchMouseEvent", type="mouseReleased",
                      x=float(x), y=float(y), button="left", buttons=0, clickCount=1)
        time.sleep(random.uniform(0.05, 0.15))

    def wheel(self, notches):
        """notches: OS convention (negative = scroll down)."""
        sign = -1 if notches < 0 else 1
        left = abs(notches)
        ppn = getattr(self, "ppn", 100)
        while left > 0:
            step = min(left, random.choice([1, 1, 2]))
            self.cdp.send("Input.dispatchMouseEvent", type="mouseWheel",
                          x=float(self.px), y=float(self.py),
                          deltaX=0, deltaY=float(-sign * step * ppn))
            left -= step
            time.sleep(random.uniform(0.04, 0.11))
        time.sleep(random.uniform(0.2, 0.5))
