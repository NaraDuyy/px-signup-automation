import ctypes, sys, time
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

lib = ctypes.CDLL(DLL)
lib.interception_create_context.restype = ctypes.c_void_p
lib.interception_destroy_context.argtypes = [ctypes.c_void_p]
lib.interception_send.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.POINTER(Stroke), ctypes.c_uint]
lib.interception_send.restype = ctypes.c_int
lib.interception_is_invalid.argtypes = [ctypes.c_int]
lib.interception_is_invalid.restype = ctypes.c_int
lib.interception_get_hardware_id.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p, ctypes.c_uint]
lib.interception_get_hardware_id.restype = ctypes.c_uint

ctx = lib.interception_create_context()
print("ctx=%s" % bool(ctx))
print("stroke_size=%d union=%d mouse=%d key=%d" % (ctypes.sizeof(Stroke), ctypes.sizeof(U), ctypes.sizeof(MouseStroke), ctypes.sizeof(KeyStroke)))

for dev in list(range(1, 11)) + list(range(11, 21)):
    inv = lib.interception_is_invalid(dev)
    hwid = (ctypes.c_ushort * 512)()
    n = lib.interception_get_hardware_id(ctx, dev, ctypes.byref(hwid), 1024)
    name = bytes(hwid).decode('utf-16-le', 'ignore').split('\x00')[0] if n else ''
    print("dev=%d invalid=%d hwid=%r" % (dev, inv, name[:60]))

user32 = ctypes.WinDLL("user32", use_last_error=True)
p = wintypes.POINT()
user32.GetCursorPos(ctypes.byref(p))
print("cursor_before=%d,%d" % (p.x, p.y))

for dev in range(11, 21):
    s = Stroke()
    s.type = dev
    s.u.mouse.units = 0
    s.u.mouse.flags = 0
    s.u.mouse.rolling = 0
    s.u.mouse.x = 5
    s.u.mouse.y = 5
    s.u.mouse.information = 0
    r = lib.interception_send(ctx, dev, ctypes.byref(s), 1)
    print("send_mouse dev=%d ret=%d err=%d" % (dev, r, ctypes.get_last_error()))
    time.sleep(0.1)

time.sleep(0.4)
p2 = wintypes.POINT()
user32.GetCursorPos(ctypes.byref(p2))
print("cursor_after=%d,%d" % (p2.x, p2.y))
lib.interception_destroy_context(ctx)
