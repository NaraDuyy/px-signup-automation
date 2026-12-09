"""OS-level input via Win32 SendInput — indistinguishable from a real user.

Everything here goes through the real Windows input queue: mouse moves with
easing + jitter, real click press/release, unicode keystrokes. PX reads this
input stream as genuine because at the OS layer it IS genuine.

Coordinate mapping: CDP gives viewport (CSS px) coordinates; this module maps
them to physical screen coordinates through the WebView2 host window's client
area, with DPI-scale correction.
"""

import ctypes
import random
import time
from ctypes import wintypes

user32 = ctypes.windll.user32

INPUT_MOUSE = 0
INPUT_KEYBOARD = 1
MOUSEEVENTF_MOVE = 0x0001
MOUSEEVENTF_ABSOLUTE = 0x8000
MOUSEEVENTF_LEFTDOWN = 0x0002
MOUSEEVENTF_LEFTUP = 0x0004
MOUSEEVENTF_WHEEL = 0x0800
KEYEVENTF_KEYUP = 0x0002
KEYEVENTF_UNICODE = 0x0004

VK_BACK = 0x08
VK_TAB = 0x09
VK_RETURN = 0x0D
VK_CONTROL = 0x11
VK_A = 0x41

SM_XVIRTUALSCREEN, SM_YVIRTUALSCREEN = 76, 77
SM_CXSCREEN, SM_CYSCREEN = 0, 1

_HWND = None
_scale = 1.0


class MOUSEINPUT(ctypes.Structure):
    _fields_ = [("dx", wintypes.LONG), ("dy", wintypes.LONG),
                ("mouseData", wintypes.DWORD), ("dwFlags", wintypes.DWORD),
                ("time", wintypes.DWORD), ("dwExtraInfo", ctypes.POINTER(ctypes.c_ulong))]


class KEYBDINPUT(ctypes.Structure):
    _fields_ = [("wVk", wintypes.WORD), ("wScan", wintypes.WORD),
                ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD),
                ("dwExtraInfo", ctypes.POINTER(ctypes.c_ulong))]


class _U(ctypes.Union):
    _fields_ = [("mi", MOUSEINPUT), ("ki", KEYBDINPUT)]


class INPUT(ctypes.Structure):
    _fields_ = [("type", wintypes.DWORD), ("u", _U)]


def _send(inputs):
    arr = (INPUT * len(inputs))(*inputs)
    user32.SendInput(len(arr), ctypes.byref(arr), ctypes.sizeof(INPUT))


def _mouse(dx, dy, flags):
    inp = INPUT(type=INPUT_MOUSE)
    inp.u.mi = MOUSEINPUT(dx, dy, 0, flags, 0, None)
    _send([inp])


def _key(vk, up=False):
    inp = INPUT(type=INPUT_KEYBOARD)
    inp.u.ki = KEYBDINPUT(vk, 0, KEYEVENTF_KEYUP if up else 0, 0, None)
    _send([inp])


def _char(ch):
    inp = INPUT(type=INPUT_KEYBOARD)
    inp.u.ki = KEYBDINPUT(0, ord(ch), KEYEVENTF_UNICODE, 0, None)
    up = INPUT(type=INPUT_KEYBOARD)
    up.u.ki = KEYBDINPUT(0, ord(ch), KEYEVENTF_UNICODE | KEYEVENTF_KEYUP, 0, None)
    _send([inp, up])


_VK_SHIFT = 16
_VK_OEM_MINUS = 0xBD
_SHIFTED = {
    "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6", "&": "7",
    "*": "8", "(": "9", ")": "0", "_": "-", "+": "=", "{": "[", "}": "]",
    ":": ";", '"': "'", "<": ",", ">": ".", "?": "/", "~": "`", "|": "\\",
}


def type_text_human(text, lo=0.05, hi=0.14):
    """Type with real virtual-key events (keydown/keypress/keyup), one at a
    time. Chromium then reports KeyboardEvent.key/code and per-character
    timing, which a single Input.insertText does not produce at all."""
    for ch in text:
        need_shift = False
        if ch.isalpha():
            vk = ord(ch.upper())
            need_shift = ch.isupper()
        elif ch.isdigit():
            vk = ord(ch)
        elif ch in _SHIFTED:
            base = _SHIFTED[ch]
            vk = _VK_OEM_MINUS if base == "-" else ord(base.upper())
            need_shift = True
        elif ch == " ":
            vk = 32
        else:
            _char(ch)
            time.sleep(random.uniform(lo, hi))
            continue
        if need_shift:
            _key(_VK_SHIFT)
            time.sleep(0.012)
        _key(vk)
        time.sleep(random.uniform(0.018, 0.05))
        _key(vk, True)
        if need_shift:
            time.sleep(0.012)
            _key(_VK_SHIFT, True)
        time.sleep(random.uniform(lo, hi))


def wheel(notches):
    """Vertical wheel; negative scrolls down."""
    inp = INPUT(type=INPUT_MOUSE)
    inp.u.mi = MOUSEINPUT(0, 0, int(notches) * 120, MOUSEEVENTF_WHEEL, 0, None)
    _send([inp])


def find_host_window(title="Roblox Signup (WebView2 host)"):
    global _HWND
    _HWND = user32.FindWindowW(None, title)
    return _HWND


def client_origin():
    """Screen coordinates of the host window's client area origin."""
    if not _HWND:
        raise RuntimeError("host window not found")
    pt = wintypes.POINT(0, 0)
    user32.ClientToScreen(_HWND, ctypes.byref(pt))
    return pt.x, pt.y


def set_scale(css_width):
    """Calibrate CSS px -> physical px using the viewport width."""
    global _scale
    if not _HWND:
        return
    rect = wintypes.RECT()
    user32.GetClientRect(_HWND, ctypes.byref(rect))
    if css_width > 0:
        _scale = (rect.right - rect.left) / float(css_width)
    return _scale


def to_screen(cx, cy):
    ox, oy = client_origin()
    return int(ox + cx * _scale), int(oy + cy * _scale)


def focus():
    if not _HWND:
        return False
    user32.SetForegroundWindow(_HWND)
    time.sleep(0.3)
    return True


def move_to(cx, cy, dur=None):
    """Move to a viewport coordinate with an eased path + jitter."""
    x, y = to_screen(cx, cy)
    steps = random.randint(12, 20)
    if dur is None:
        dur = random.uniform(0.25, 0.5)
    user32.SetCursorPos(x, y) if steps <= 1 else None
    prev_x, prev_y = x, y
    # start from the current cursor position
    cpt = wintypes.POINT()
    user32.GetCursorPos(ctypes.byref(cpt))
    sx, sy = cpt.x, cpt.y
    for i in range(1, steps + 1):
        t = i / float(steps)
        e = t * t * (3 - 2 * t)  # smoothstep
        ix = round(sx + (x - sx) * e) + random.randint(-2, 2)
        iy = round(sy + (y - sy) * e) + random.randint(-2, 2)
        user32.SetCursorPos(ix, iy)
        time.sleep(dur / steps)
    user32.SetCursorPos(x, y)
    time.sleep(random.uniform(0.05, 0.12))


def click_at(cx, cy):
    move_to(cx, cy)
    time.sleep(random.uniform(0.08, 0.25))
    _mouse(0, 0, MOUSEEVENTF_LEFTDOWN)
    time.sleep(random.uniform(0.06, 0.16))
    _mouse(0, 0, MOUSEEVENTF_LEFTUP)


def type_text(text):
    for ch in text:
        _char(ch)
        time.sleep(random.uniform(0.06, 0.16))
        if random.random() < 0.08:
            time.sleep(random.uniform(0.2, 0.5))


def press_key(vk):
    _key(vk)
    time.sleep(random.uniform(0.04, 0.09))
    _key(vk, up=True)


def ctrl_a():
    _key(VK_CONTROL)
    time.sleep(0.05)
    _key(VK_A)
    time.sleep(0.05)
    _key(VK_A, up=True)
    _key(VK_CONTROL, up=True)


def pause(kind="short"):
    if kind == "short":
        time.sleep(random.uniform(0.3, 0.9))
    elif kind == "medium":
        time.sleep(random.uniform(0.9, 1.8))
    else:
        time.sleep(random.uniform(1.5, 3.0))


# ---------------------------------------------------------------- input mutex
# SendInput goes to whatever window owns the foreground, so two instances on the
# same desktop would type into each other's forms. Every instance takes this
# named mutex for the duration of its input phase.
_INPUT_MUTEX = None


def acquire_input_lock(timeout=600, name=r"Global\px_input_lock"):
    """Block until this process owns the desktop input lock. Returns a handle."""
    global _INPUT_MUTEX
    kernel32 = ctypes.windll.kernel32
    handle = kernel32.CreateMutexW(None, False, name)
    if not handle:
        return None
    WAIT_OBJECT_0, WAIT_ABANDONED, WAIT_TIMEOUT = 0x0, 0x80, 0x102
    rc = kernel32.WaitForSingleObject(handle, int(timeout * 1000))
    if rc in (WAIT_OBJECT_0, WAIT_ABANDONED):
        _INPUT_MUTEX = handle
        return handle
    kernel32.CloseHandle(handle)
    return None


def release_input_lock():
    global _INPUT_MUTEX
    if _INPUT_MUTEX:
        kernel32 = ctypes.windll.kernel32
        kernel32.ReleaseMutex(_INPUT_MUTEX)
        kernel32.CloseHandle(_INPUT_MUTEX)
        _INPUT_MUTEX = None
