"""Read/write the client's cookie store (JSON + base64 DPAPI blob).

    python cookie_store2.py show
    python cookie_store2.py set <account_index>     # inject .ROBLOSECURITY
"""
import base64
import ctypes
import ctypes.wintypes as wt
import json
import pathlib
import shutil
import sys

STORE = pathlib.Path(r"C:\Users\ADMIN\AppData\Local\Roblox\LocalStorage\RobloxCookies.dat")
TEST = pathlib.Path(r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado"
                    r"\captcha_v2_accounts_2026_11_28.txt")
crypt32 = ctypes.windll.crypt32
kernel32 = ctypes.windll.kernel32


class DATA_BLOB(ctypes.Structure):
    _fields_ = [("cbData", wt.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]


def _blob(data: bytes) -> DATA_BLOB:
    buf = ctypes.create_string_buffer(data, len(data))
    return DATA_BLOB(len(data), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char)))


def unprotect(data: bytes) -> bytes:
    pin, pout = _blob(data), DATA_BLOB()
    if not crypt32.CryptUnprotectData(ctypes.byref(pin), None, None, None, None, 0,
                                      ctypes.byref(pout)):
        raise OSError("CryptUnprotectData failed: %d" % kernel32.GetLastError())
    out = ctypes.string_at(pout.pbData, pout.cbData)
    kernel32.LocalFree(pout.pbData)
    return out


def protect(data: bytes) -> bytes:
    pin, pout = _blob(data), DATA_BLOB()
    if not crypt32.CryptProtectData(ctypes.byref(pin), None, None, None, None, 0,
                                    ctypes.byref(pout)):
        raise OSError("CryptProtectData failed: %d" % kernel32.GetLastError())
    out = ctypes.string_at(pout.pbData, pout.cbData)
    kernel32.LocalFree(pout.pbData)
    return out


def load():
    outer = json.loads(STORE.read_text(encoding="utf-8", errors="replace"))
    inner = unprotect(base64.b64decode(outer["CookiesData"]))
    return outer, inner


def show():
    outer, inner = load()
    print("outer keys:", list(outer))
    txt = inner.decode("utf-8", errors="replace")
    print("inner size:", len(inner), "| starts:", txt[:1])
    try:
        j = json.loads(txt)
    except Exception:
        print("not json; first field:", txt.split("=")[0][:40])
        return
    print("inner type:", type(j).__name__)
    if isinstance(j, list):
        print("inner list n=%d" % len(j))
        if j and isinstance(j[0], dict):
            print("item keys:", list(j[0])[:12])
            print("item sample (values hidden):",
                  {k: ("<str:%d>" % len(str(v)) if k.lower() in ("value", "cookie", "data")
                       else v) for k, v in list(j[0].items())[:8]})
    elif isinstance(j, dict):
        print("inner keys:", list(j)[:8])
        for k, v in list(j.items())[:4]:
            if isinstance(v, list):
                print("  %s: list n=%d" % (k, len(v)))
                if v and isinstance(v[0], dict):
                    print("    item keys:", list(v[0])[:12])
            else:
                print("  %s: %s" % (k, type(v).__name__))


def set_cookie(idx):
    line = [l.strip() for l in TEST.read_text(encoding="utf-8").splitlines() if l.strip()][idx]
    user, pw, ck = line.split(":", 2)
    outer, inner = load()
    data = json.loads(inner.decode("utf-8", errors="replace"))
    print("account:", user)

    items = data if isinstance(data, list) else data.get("Cookies") or []
    print("cookie entries:", len(items))
    hit = False
    for item in items:
        name = str(item.get("Name") or item.get("name") or "")
        if name.lower() == ".roblosecurity":
            key = "Value" if "Value" in item else "value"
            item[key] = ck
            hit = True
    if not hit:
        print("no .ROBLOSECURITY entry; keys of first:", list(items[0]) if items else "none")
        return
    shutil.copy2(STORE, str(STORE) + ".bak_inject")
    payload = json.dumps(data, separators=(",", ":")).encode()
    outer["CookiesData"] = base64.b64encode(protect(payload)).decode()
    STORE.write_text(json.dumps(outer), encoding="utf-8")
    print("injected ->", STORE.name, "| backup .bak_inject")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "set":
        set_cookie(int(sys.argv[2]) if len(sys.argv) > 2 else 0)
    else:
        show()
