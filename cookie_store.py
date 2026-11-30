"""Inspect (and later write) the client's cookie store: RobloxCookies.dat.

The client keeps its session in a DPAPI-protected blob. Reading it tells us the
exact schema; writing one lets the client start already logged in, with no
browser and no WebLogin ticket exchange.

    python cookie_store.py show
"""
import ctypes
import ctypes.wintypes as wt
import json
import pathlib
import sys

STORE = pathlib.Path(r"C:\Users\ADMIN\AppData\Local\Roblox\LocalStorage\RobloxCookies.dat")

crypt32 = ctypes.windll.crypt32
kernel32 = ctypes.windll.kernel32


class DATA_BLOB(ctypes.Structure):
    _fields_ = [("cbData", wt.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]


def _blob(data: bytes) -> DATA_BLOB:
    buf = ctypes.create_string_buffer(data, len(data))
    return DATA_BLOB(len(data), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char)))


def unprotect(data: bytes):
    pin, pout = _blob(data), DATA_BLOB()
    ok = crypt32.CryptUnprotectData(ctypes.byref(pin), None, None, None, None, 0,
                                    ctypes.byref(pout))
    if not ok:
        raise OSError("CryptUnprotectData failed: %d" % kernel32.GetLastError())
    out = ctypes.string_at(pout.pbData, pout.cbData)
    kernel32.LocalFree(pout.pbData)
    return out


def protect(data: bytes):
    pin, pout = _blob(data), DATA_BLOB()
    ok = crypt32.CryptProtectData(ctypes.byref(pin), None, None, None, None, 0,
                                  ctypes.byref(pout))
    if not ok:
        raise OSError("CryptProtectData failed: %d" % kernel32.GetLastError())
    out = ctypes.string_at(pout.pbData, pout.cbData)
    kernel32.LocalFree(pout.pbData)
    return out


def show():
    raw = STORE.read_bytes()
    print("size:", len(raw), "| header:", raw[:8].hex())
    try:
        plain = unprotect(raw)
    except OSError as e:
        print("cannot decrypt:", e)
        return
    print("decrypted size:", len(plain))
    txt = plain.decode("utf-8", errors="replace")
    print("shape:", txt[:1], "| first 60 chars of structure:",
          txt[:60].replace("\n", "\\n")[:60])
    try:
        j = json.loads(txt)
        print("json keys:", list(j)[:6] if isinstance(j, dict) else type(j).__name__)
        if isinstance(j, dict):
            for k, v in list(j.items())[:3]:
                print("  %s -> %s" % (k, str(v)[:80]))
    except Exception:
        print("not json; lines:", len(txt.splitlines()))
        for line in txt.splitlines()[:3]:
            head = line.split("=")[0] if "=" in line else line[:20]
            print("  field:", head[:40])


if __name__ == "__main__":
    show()
