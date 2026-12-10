import ctypes, time
from ctypes import wintypes

DLL = r"C:\px-signup\Int\library\x64\interception.dll"

class MouseStroke(ctypes.Structure):
    _fields_ = [("units", ctypes.c_ushort), ("flags", ctypes.c_ushort),
                ("rolling", ctypes.c_short), ("x", ctypes.c_int),
                ("y", ctypes.c_int), ("information", ctypes.c_uint)]

class KeyStroke(ctypes.Structure):
    _fields_ = [("code", ctypes.c_ushort), ("state", ctypes.c_ushort),
                ("information", ctypes.c_uint)]

class U(ctypes.Union):
    _fields_ = [("mouse", MouseStroke), ("keyboard", KeyStroke)]

class Stroke(ctypes.Structure):
    _fields_ = [("type", ctypes.c_short), ("_pad", ctypes.c_ushort), ("u", U)]

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
lib = ctypes.CDLL(DLL)
lib.interception_create_context.restype = ctypes.c_void_p
lib.interception_destroy_context.argtypes = [ctypes.c_void_p]
lib.interception_send.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.POINTER(Stroke), ctypes.c_uint]
lib.interception_send.restype = ctypes.c_int

ctx = lib.interception_create_context()
out = []
out.append("ctx=%s" % bool(ctx))
out.append("size=%d (mouse=%d key=%d union=%d)" % (ctypes.sizeof(Stroke), ctypes.sizeof(MouseStroke), ctypes.sizeof(KeyStroke), ctypes.sizeof(U)))

user32 = ctypes.WinDLL("user32", use_last_error=True)
p = wintypes.POINT()
user32.GetCursorPos(ctypes.byref(p))
out.append("before=%d,%d" % (p.x, p.y))

for dev in (11, 12, 13):
    s = Stroke()
    s.type = dev
    s.u.mouse.units = 0
    s.u.mouse.flags = 0
    s.u.mouse.rolling = 0
    s.u.mouse.x = 30
    s.u.mouse.y = 20
    s.u.mouse.information = 0
    ctypes.set_last_error(0)
    r = lib.interception_send(ctx, dev, ctypes.byref(s), 1)
    err = ctypes.get_last_error()
    out.append("mouse dev=%d ret=%d err=%d" % (dev, r, err))
    time.sleep(0.2)

time.sleep(0.5)
p2 = wintypes.POINT()
user32.GetCursorPos(ctypes.byref(p2))
out.append("after=%d,%d" % (p2.x, p2.y))

# how many devices does the driver actually expose?
lib.interception_get_hardware_id.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p, ctypes.c_uint]
lib.interception_get_hardware_id.restype = ctypes.c_uint
for dev in (1, 11, 12):
    buf = (ctypes.c_wchar * 512)()
    n = lib.interception_get_hardware_id(ctx, dev, ctypes.byref(buf), 1024)
    out.append("hwid dev=%d n=%d val=%r" % (dev, n, str(buf[:40])))

lib.interception_destroy_context(ctx)
open(r"C:\px-signup\int_probe2.txt", "w").write("\n".join(out))
print("\n".join(out))
