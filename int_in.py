"""Hardware-level input via the Interception driver (bypasses injected-input filtering)."""
import ctypes, sys, time
from ctypes import wintypes

DLL = r"C:\px-signup\Int\library\x64\interception.dll"

MOUSE_ID = 11
KBD_ID = 1

LEFT_DOWN, LEFT_UP, RIGHT_DOWN, RIGHT_UP, MIDDLE_DOWN, MIDDLE_UP = 0x001, 0x002, 0x004, 0x008, 0x010, 0x020
WHEEL, HWHEEL = 0x400, 0x800

KEY_DOWN, KEY_UP, KEY_E0 = 0x00, 0x01, 0x02


class MouseStroke(ctypes.Structure):
    _fields_ = [("units", ctypes.c_ushort), ("flags", ctypes.c_ushort),
                ("rolling", ctypes.c_short), ("x", ctypes.c_int),
                ("y", ctypes.c_int), ("information", ctypes.c_uint)]


class KeyStroke(ctypes.Structure):
    _fields_ = [("code", ctypes.c_ushort), ("state", ctypes.c_ushort),
                ("information", ctypes.c_uint)]


class StrokeUnion(ctypes.Union):
    _fields_ = [("mouse", MouseStroke), ("keyboard", KeyStroke)]


class Stroke(ctypes.Structure):
    _fields_ = [("type", ctypes.c_short), ("_pad", ctypes.c_ushort), ("u", StrokeUnion)]


lib = ctypes.CDLL(DLL)
lib.interception_create_context.restype = ctypes.c_void_p
lib.interception_destroy_context.argtypes = [ctypes.c_void_p]
lib.interception_send.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.POINTER(Stroke), ctypes.c_uint]
lib.interception_send.restype = ctypes.c_int

ctx = lib.interception_create_context()
if not ctx:
    print("NO_CONTEXT")
    sys.exit(2)

user32 = ctypes.WinDLL("user32", use_last_error=True)


def cursor():
    p = wintypes.POINT()
    user32.GetCursorPos(ctypes.byref(p))
    return p.x, p.y


def _send_mouse(units, flags, rolling, x, y):
    s = Stroke()
    s.type = MOUSE_ID
    s.u.mouse.units = units
    s.u.mouse.flags = flags
    s.u.mouse.rolling = rolling
    s.u.mouse.x = int(x)
    s.u.mouse.y = int(y)
    s.u.mouse.information = 0
    return lib.interception_send(ctx, MOUSE_ID, ctypes.byref(s), 1)


def move_to(x, y, steps=6):
    cx, cy = cursor()
    dx, dy = int(x) - cx, int(y) - cy
    if dx == 0 and dy == 0:
        return True
    for i in range(1, steps + 1):
        _send_mouse(0, 0, 0, int(dx / steps), int(dy / steps))
        time.sleep(0.012)
    # correction pass
    for _ in range(6):
        cx, cy = cursor()
        dx, dy = int(x) - cx, int(y) - cy
        if abs(dx) <= 1 and abs(dy) <= 1:
            break
        _send_mouse(0, 0, 0, dx, dy)
        time.sleep(0.03)
    return True


def click(x, y, hold=0.05, settle=0.35):
    move_to(x, y)
    time.sleep(0.06)
    _send_mouse(0, LEFT_DOWN, 0, 0, 0)
    time.sleep(hold)
    _send_mouse(0, LEFT_UP, 0, 0, 0)
    time.sleep(settle)


def dblclick(x, y, gap=0.06, settle=0.35):
    move_to(x, y)
    time.sleep(0.06)
    for _ in range(2):
        _send_mouse(0, LEFT_DOWN, 0, 0, 0)
        time.sleep(0.04)
        _send_mouse(0, LEFT_UP, 0, 0, 0)
        time.sleep(gap)
    time.sleep(settle)


def press_hold(x, y, hold=0.45):
    move_to(x, y)
    time.sleep(0.08)
    _send_mouse(0, LEFT_DOWN, 0, 0, 0)
    time.sleep(hold)


def release():
    _send_mouse(0, LEFT_UP, 0, 0, 0)
    time.sleep(0.1)


def drag(x1, y1, x2, y2, steps=25, hold=0.25):
    move_to(x1, y1)
    time.sleep(0.08)
    _send_mouse(0, LEFT_DOWN, 0, 0, 0)
    time.sleep(hold)
    cx, cy = x1, y1
    for i in range(1, steps + 1):
        nx = int(x1 + (x2 - x1) * i / steps)
        ny = int(y1 + (y2 - y1) * i / steps)
        _send_mouse(0, 0, 0, nx - cx, ny - cy)
        cx, cy = nx, ny
        time.sleep(0.02)
    time.sleep(0.15)
    _send_mouse(0, LEFT_UP, 0, 0, 0)
    time.sleep(0.45)


def wheel(x, y, notches):
    move_to(x, y)
    time.sleep(0.06)
    step = 120 if notches > 0 else -120
    for _ in range(abs(notches)):
        s = Stroke()
        s.type = MOUSE_ID
        s.u.mouse.units = 0
        s.u.mouse.flags = WHEEL
        s.u.mouse.rolling = step
        s.u.mouse.x = 0
        s.u.mouse.y = 0
        s.u.mouse.information = 0
        lib.interception_send(ctx, MOUSE_ID, ctypes.byref(s), 1)
        time.sleep(0.09)
    time.sleep(0.2)


SCAN = {
    '1': 0x02, '2': 0x03, '3': 0x04, '4': 0x05, '5': 0x06, '6': 0x07, '7': 0x08, '8': 0x09, '9': 0x0A, '0': 0x0B,
    '-': 0x0C, '=': 0x0D, 'q': 0x10, 'w': 0x11, 'e': 0x12, 'r': 0x13, 't': 0x14, 'y': 0x15, 'u': 0x16, 'i': 0x17,
    'o': 0x18, 'p': 0x19, '[': 0x1A, ']': 0x1B, 'a': 0x1E, 's': 0x1F, 'd': 0x20, 'f': 0x21, 'g': 0x22, 'h': 0x23,
    'j': 0x24, 'k': 0x25, 'l': 0x26, ';': 0x27, "'": 0x28, '`': 0x29, '\\': 0x2B, 'z': 0x2C, 'x': 0x2D, 'c': 0x2E,
    'v': 0x2F, 'b': 0x30, 'n': 0x31, 'm': 0x32, ',': 0x33, '.': 0x34, '/': 0x35, ' ': 0x39,
}
SHIFT = {'!': '1', '@': '2', '#': '3', '$': '4', '%': '5', '^': '6', '&': '7', '*': '8', '(': '9', ')': '0',
         '_': '-', '+': '=', '{': '[', '}': ']', '|': '\\', ':': ';', '"': "'", '<': ',', '>': '.', '?': '/'}
NAMED = {'TAB': 0x0F, 'ENTER': 0x1C, 'ESC': 0x01, 'BACKSPACE': 0x0E, 'SPACE': 0x39,
         'UP': 0x48, 'DOWN': 0x50, 'LEFT': 0x4B, 'RIGHT': 0x4D, 'HOME': 0x47, 'END': 0x4F,
         'PGUP': 0x49, 'PGDN': 0x51, 'DELETE': 0x53}


def _key(code, up=False, e0=False):
    s = Stroke()
    s.type = KBD_ID
    s.u.keyboard.code = code
    s.u.keyboard.state = (KEY_UP if up else KEY_DOWN) | (KEY_E0 if e0 else 0)
    s.u.keyboard.information = 0
    lib.interception_send(ctx, KBD_ID, ctypes.byref(s), 1)


def key(name, hold=0.05):
    code = NAMED[name.upper()]
    _key(code, False)
    time.sleep(hold)
    _key(code, True)
    time.sleep(0.08)


def type_text(text, gap=0.035):
    for ch in text:
        if ch in SHIFT:
            base = SHIFT[ch]
            _key(0x2A, False)
            time.sleep(0.02)
            _key(SCAN[base], False)
            time.sleep(0.03)
            _key(SCAN[base], True)
            time.sleep(0.02)
            _key(0x2A, True)
        elif ch.isupper():
            base = ch.lower()
            _key(0x2A, False)
            time.sleep(0.02)
            _key(SCAN[base], False)
            time.sleep(0.03)
            _key(SCAN[base], True)
            time.sleep(0.02)
            _key(0x2A, True)
        elif ch in SCAN:
            _key(SCAN[ch], False)
            time.sleep(0.03)
            _key(SCAN[ch], True)
        else:
            raise ValueError("no scancode for %r" % ch)
        time.sleep(gap)
    time.sleep(0.15)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "pos"
    try:
        if cmd == "pos":
            print("cursor=%s,%s" % cursor())
        elif cmd == "move":
            move_to(int(sys.argv[2]), int(sys.argv[3]))
            print("cursor=%s,%s" % cursor())
        elif cmd == "click":
            click(int(sys.argv[2]), int(sys.argv[3]))
            print("clicked %s,%s cursor=%s,%s" % (sys.argv[2], sys.argv[3], *cursor()))
        elif cmd == "dblclick":
            dblclick(int(sys.argv[2]), int(sys.argv[3]))
            print("dblclicked %s,%s" % (sys.argv[2], sys.argv[3]))
        elif cmd == "drag":
            drag(int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]))
            print("dragged")
        elif cmd == "wheel":
            wheel(int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]))
            print("wheeled")
        elif cmd == "type":
            type_text(sys.argv[2])
            print("typed %d chars" % len(sys.argv[2]))
        elif cmd == "key":
            key(sys.argv[2])
            print("key %s" % sys.argv[2])
        else:
            print("unknown cmd")
    finally:
        lib.interception_destroy_context(ctx)
