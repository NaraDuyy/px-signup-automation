import base64
import ctypes
import ctypes.wintypes as w
import json
import os
import re

LOCAL = os.environ.get("LOCALAPPDATA", r"C:\Users\ADMIN\AppData\Local")
DAT = os.path.join(LOCAL, "Roblox", "LocalStorage", "RobloxCookies.dat")


class DATA_BLOB(ctypes.Structure):
    _fields_ = [("cbData", w.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]


def dpapi(blob):
    buf = ctypes.create_string_buffer(bytes(blob), len(blob))
    din = DATA_BLOB(len(blob), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char)))
    dout = DATA_BLOB()
    if not ctypes.windll.crypt32.CryptUnprotectData(
        ctypes.byref(din), None, None, None, None, 0, ctypes.byref(dout)
    ):
        return None
    data = ctypes.string_at(dout.pbData, dout.cbData)
    ctypes.windll.kernel32.LocalFree(dout.pbData)
    return data


j = json.load(open(DAT, "r", encoding="utf-8"))
raw = dpapi(base64.b64decode(j["CookiesData"]))
txt = raw.decode("latin1")
print("len", len(txt))
print("repr_head", repr(txt[:700]))
idx = txt.find(".ROBLOSECURITY")
print("idx", idx)
print("repr_at_cookie", repr(txt[max(0, idx - 220): idx + 60]))
