import ctypes, ctypes.wintypes as w

user32 = ctypes.windll.user32
EnumWindows = user32.EnumWindows
EnumWindowsProc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
GetWindowTextW = user32.GetWindowTextW
GetWindowTextLengthW = user32.GetWindowTextLengthW
IsWindowVisible = user32.IsWindowVisible
GetClientRect = user32.GetClientRect
ClientToScreen = user32.ClientToScreen
GetClassNameW = user32.GetClassNameW

class RECT(ctypes.Structure):
    _fields_ = [("left", ctypes.c_long), ("top", ctypes.c_long),
                ("right", ctypes.c_long), ("bottom", ctypes.c_long)]

class POINT(ctypes.Structure):
    _fields_ = [("x", ctypes.c_long), ("y", ctypes.c_long)]

rows = []
def cb(hwnd, _):
    if not IsWindowVisible(hwnd):
        return True
    n = GetWindowTextLengthW(hwnd)
    if n == 0:
        return True
    buf = ctypes.create_unicode_buffer(n + 1)
    GetWindowTextW(hwnd, buf, n + 1)
    title = buf.value
    cls = ctypes.create_unicode_buffer(256)
    GetClassNameW(hwnd, cls, 256)
    low = (title + " " + cls.value).lower()
    if not any(k in low for k in ("ld", "leidian", "dnplayer", "player")):
        return True
    r = RECT()
    GetClientRect(hwnd, ctypes.byref(r))
    pt = POINT(0, 0)
    ClientToScreen(hwnd, ctypes.byref(pt))
    rows.append((hwnd, title[:60], cls.value[:40], pt.x, pt.y, r.right, r.bottom))
    return True

EnumWindows(EnumWindowsProc(cb), None)
print(f"windows={len(rows)}")
for r in rows:
    print(f"hwnd={r[0]} title={r[1]!r} cls={r[2]!r} origin=({r[3]},{r[4]}) clientsz=({r[5]}x{r[6]})")
