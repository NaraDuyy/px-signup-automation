"""Press-and-hold the Arkose button in the Roblox client window with real OS input."""
import ctypes
import os
import ctypes.wintypes as wt
import sys
import time

user32 = ctypes.windll.user32
user32.SetProcessDPIAware()


def find_window(title_part="Roblox"):
    found = []

    @ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)
    def cb(hwnd, lparam):
        if not user32.IsWindowVisible(hwnd):
            return True
        n = user32.GetWindowTextLengthW(hwnd)
        if n:
            buf = ctypes.create_unicode_buffer(n + 1)
            user32.GetWindowTextW(hwnd, buf, n + 1)
            if title_part.lower() in buf.value.lower():
                found.append((hwnd, buf.value))
        return True

    user32.EnumWindows(cb, 0)
    return found


def hold(hwnd, seconds=6.0, dx=0, dy=0):
    rect = wt.RECT()
    user32.GetWindowRect(hwnd, ctypes.byref(rect))
    cx = (rect.left + rect.right) // 2 + dx
    cy = (rect.top + rect.bottom) // 2 + dy
    user32.SetForegroundWindow(hwnd)
    time.sleep(0.6)
    user32.SetCursorPos(cx, cy)
    time.sleep(0.3)
    user32.mouse_event(0x0002, 0, 0, 0, 0)          # LEFTDOWN
    time.sleep(seconds)
    user32.mouse_event(0x0004, 0, 0, 0, 0)          # LEFTUP
    return cx, cy


if __name__ == "__main__":
    secs = float(sys.argv[1]) if len(sys.argv) > 1 else 6.0
    wins = find_window("Roblox")
    print("windows:", [(h, t) for h, t in wins][:5])
    if not wins:
        raise SystemExit("no Roblox window")
    hwnd = wins[0][0]
    dx = int(os.environ.get("HOLD_DX", "0"))
    dy = int(os.environ.get("HOLD_DY", "0"))
    x, y = hold(hwnd, secs, dx, dy)
    print(f"held {secs}s at {x},{y}")
