"""o11_common.py — shared helpers for the organic11 host signup stages."""
import ctypes, sys, time
from ctypes import wintypes

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2")
sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2\w5")
import win32_input as w32
import human_input as hi  # noqa: F401
from PIL import ImageGrab

u = ctypes.windll.user32
kernel32 = ctypes.windll.kernel32
E = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)


def windows():
    out = []

    def cb(h, l):
        if u.IsWindowVisible(h):
            c = ctypes.create_unicode_buffer(128); u.GetClassNameW(h, c, 128)
            if c.value == "Chrome_WidgetWin_1":
                b = ctypes.create_unicode_buffer(256); u.GetWindowTextW(h, b, 256)
                r = wintypes.RECT(); u.GetWindowRect(h, ctypes.byref(r))
                if b.value.strip() and (r.right - r.left) > 1000:
                    out.append((h, b.value))
        return True

    u.EnumWindows(E(cb), 0)
    return out


def title_of(hwnd):
    b = ctypes.create_unicode_buffer(256); u.GetWindowTextW(hwnd, b, 256)
    return b.value


def ensure_fg(hwnd, tries=8):
    """Force hwnd into the foreground (other apps keep stealing it)."""
    for _ in range(tries):
        if u.GetForegroundWindow() == hwnd:
            return True
        u.ShowWindow(hwnd, 9)  # SW_RESTORE
        try:
            u.keybd_event(0x12, 0, 0, 0)
            u.keybd_event(0x12, 0, 2, 0)
        except Exception:
            pass
        u.SetForegroundWindow(hwnd)
        time.sleep(0.25)
        if u.GetForegroundWindow() == hwnd:
            return True
        fg = u.GetForegroundWindow()
        tid_fg = u.GetWindowThreadProcessId(fg, None)
        tid_cur = kernel32.GetCurrentThreadId()
        u.AttachThreadInput(tid_cur, tid_fg, True)
        u.SetForegroundWindow(hwnd)
        u.BringWindowToTop(hwnd)
        u.AttachThreadInput(tid_cur, tid_fg, False)
        time.sleep(0.3)
    return u.GetForegroundWindow() == hwnd


def attach():
    """Find the Chrome window, bind w32 to it, foreground it."""
    hwnd = None
    for h, t in windows():
        if "Roblox" in t or "/login" in t or "Create" in t or "Sign" in t:
            hwnd = h
            break
    if hwnd is None:
        raise SystemExit(f"no roblox chrome window; have {windows()}")
    w32._HWND = hwnd
    w32._scale = 1.0
    ensure_fg(hwnd)
    return hwnd


def shot(tag):
    ImageGrab.grab().save(rf"C:\Users\ADMIN\rbxwv2\{tag}.png")
    print("shot", tag, flush=True)
