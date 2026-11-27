"""Drop-in replacement for win32_input that drives the page through CDP.

The driver calls w32.click_at / type_text / press_key / pause / focus /
find_host_window / acquire_input_lock.  This shim implements the same surface
with CDP Input.dispatchMouseEvent / Input.dispatchKeyEvent, adding human-like
timing and small coordinate jitter, so several WebView2 windows can run at the
same time without an OS input lock.
"""
import json
import random
import time

VK_RETURN = 13
VK_ESCAPE = 27
VK_BACK = 8

_SHORT = (0.06, 0.18)
_LONG = (0.35, 0.9)


class _DummyLock:
    def release(self):
        pass


class CDPShim:
    VK_RETURN = VK_RETURN
    VK_ESCAPE = VK_ESCAPE
    VK_BACK = VK_BACK

    def __init__(self, ws, rpc, log=print):
        self.ws = ws
        self.rpc = rpc
        self.log = log
        self._scale = 1.0
        self._x = 0
        self._y = 0
        # HYBRID: clicks go through the serialized OS broker, everything else
        # (typing) stays on CDP so many windows can share one click path.
        import os as _os
        self._clickd = _os.environ.get("CLICKD_URL", "").strip()
        self._port = int(_os.environ.get("WV2_PORT", "0") or 0)

    def _broker_click(self, x, y):
        import json as _json
        import urllib.request
        body = _json.dumps({"port": self._port, "x": int(x), "y": int(y)}).encode()
        req = urllib.request.Request(self._clickd.rstrip("/") + "/click", data=body,
                                     headers={"Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=60) as r:
            return _json.loads(r.read() or b"{}").get("ok", False)

    # ---- surface used by the driver -------------------------------------
    def find_host_window(self, title):
        return True

    def set_scale(self, width):
        self._scale = 1.0

    def focus(self):
        return True

    def acquire_input_lock(self, timeout=900):
        return _DummyLock()

    def release_input_lock(self):
        pass

    def pause(self, kind="short"):
        lo, hi = _SHORT if kind == "short" else _LONG
        time.sleep(random.uniform(lo, hi))

    # ---- mouse ----------------------------------------------------------
    def _send(self, method, params):
        return self.rpc(self.ws, method, params)

    def _move(self, x, y):
        # natural arc: quadratic Bezier with a random control point, eased steps
        sx, sy = self._x, self._y
        cx = (sx + x) / 2 + random.uniform(-45, 45)
        cy = (sy + y) / 2 + random.uniform(-35, 35)
        steps = random.randint(18, 34)
        for i in range(1, steps + 1):
            t = i / steps
            e = t * t * (3 - 2 * t)                     # ease-in-out
            nx = (1 - e) ** 2 * sx + 2 * (1 - e) * e * cx + e * e * x
            ny = (1 - e) ** 2 * sy + 2 * (1 - e) * e * cy + e * e * y
            self._send("Input.dispatchMouseEvent",
                       {"type": "mouseMoved", "x": nx, "y": ny,
                        "buttons": 0, "pointerType": "mouse"})
            time.sleep(random.uniform(0.006, 0.020))
        self._x, self._y = x, y

    def hold_at(self, x, y, seconds=6.0):
        """Press and HOLD at (x, y), then release.

        The PX 'hold the button' widget only clears on a sustained press with
        small movement while held -- a click (or a synthetic JS mousedown with
        no duration) leaves it up.
        """
        self._move(x, y)
        time.sleep(random.uniform(0.08, 0.2))
        self._send("Input.dispatchMouseEvent",
                   {"type": "mousePressed", "x": x, "y": y, "button": "left",
                    "buttons": 1, "clickCount": 1, "pointerType": "mouse"})
        end = time.time() + seconds
        while time.time() < end:
            self._send("Input.dispatchMouseEvent",
                       {"type": "mouseMoved", "x": x + random.uniform(-1.5, 1.5),
                        "y": y + random.uniform(-1.5, 1.5), "buttons": 1,
                        "pointerType": "mouse"})
            time.sleep(random.uniform(0.25, 0.7))
        self._send("Input.dispatchMouseEvent",
                   {"type": "mouseReleased", "x": x, "y": y, "button": "left",
                    "buttons": 0, "clickCount": 1, "pointerType": "mouse"})
        return True

    def click_at(self, x, y):
        # only submit-button clicks go through the serialized OS broker; menu /
        # dropdown clicks stay on CDP because they need sub-second timing
        if self._clickd and getattr(self, "_submit_next", False):
            self._submit_next = False
            try:
                return self._broker_click(x, y)
            except Exception:
                pass  # broker down -> fall back to CDP so the window still runs
        # slight overshoot then settle on the target, like a hand would
        ox = x + random.uniform(-6, 6)
        oy = y + random.uniform(-5, 5)
        self._move(ox, oy)
        time.sleep(random.uniform(0.05, 0.12))
        self._move(x + random.uniform(-1.5, 1.5), y + random.uniform(-1.5, 1.5))
        time.sleep(random.uniform(0.15, 0.45))          # hover dwell
        self._send("Input.dispatchMouseEvent",
                   {"type": "mousePressed", "x": x, "y": y, "button": "left",
                    "buttons": 1, "clickCount": 1, "pointerType": "mouse"})
        time.sleep(random.uniform(0.06, 0.16))
        self._send("Input.dispatchMouseEvent",
                   {"type": "mouseReleased", "x": x, "y": y, "button": "left",
                    "buttons": 0, "clickCount": 1, "pointerType": "mouse"})
        time.sleep(random.uniform(0.05, 0.15))
        return True

    # ---- keyboard -------------------------------------------------------
    def type_text(self, text):
        for ch in text:
            self._send("Input.dispatchKeyEvent",
                       {"type": "keyDown", "text": ch, "unmodifiedText": ch,
                        "key": ch, "code": "", "windowsVirtualKeyCode": 0})
            self._send("Input.dispatchKeyEvent",
                       {"type": "keyUp", "key": ch, "code": "",
                        "windowsVirtualKeyCode": 0})
            time.sleep(random.uniform(0.04, 0.16))
        return True

    def ctrl_a(self):
        """Select-all inside the focused field (Ctrl+A)."""
        self._send("Input.dispatchKeyEvent",
                   {"type": "keyDown", "key": "Control", "code": "ControlLeft",
                    "windowsVirtualKeyCode": 17, "modifiers": 2})
        for ev in ("keyDown", "keyUp"):
            self._send("Input.dispatchKeyEvent",
                       {"type": ev, "key": "a", "code": "KeyA",
                        "windowsVirtualKeyCode": 65, "modifiers": 2,
                        "text": "a" if ev == "keyDown" else ""})
        self._send("Input.dispatchKeyEvent",
                   {"type": "keyUp", "key": "Control", "code": "ControlLeft",
                    "windowsVirtualKeyCode": 17})
        time.sleep(random.uniform(0.05, 0.12))
        return True

    def press_key(self, vk):
        names = {VK_RETURN: ("Enter", 13, "\r"), VK_ESCAPE: ("Escape", 27, ""),
                 VK_BACK: ("Backspace", 8, "")}
        key, code, text = names.get(vk, ("", vk, ""))
        self._send("Input.dispatchKeyEvent",
                   {"type": "keyDown", "key": key, "windowsVirtualKeyCode": code,
                    "nativeVirtualKeyCode": code, "text": text})
        time.sleep(random.uniform(0.05, 0.12))
        self._send("Input.dispatchKeyEvent",
                   {"type": "keyUp", "key": key, "windowsVirtualKeyCode": code,
                    "nativeVirtualKeyCode": code})
        return True
