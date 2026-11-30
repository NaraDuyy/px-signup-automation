"""Inject .ROBLOSECURITY into the client's cookie store (Netscape format inside
a base64 DPAPI blob).

    python cookie_store3.py set <account_index>
    python cookie_store3.py show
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


def load_lines():
    outer = json.loads(STORE.read_text(encoding="utf-8", errors="replace"))
    inner = unprotect(base64.b64decode(outer["CookiesData"]))
    return outer, inner.decode("utf-8", errors="replace")


def show():
    outer, txt = load_lines()
    lines = [l for l in txt.splitlines() if l.strip()]
    print("lines:", len(lines), "| version:", outer.get("CookiesVersion"))
    for l in lines[:6]:
        f = l.split("\t")
        print("  %-28s fields=%d name=%s" % (f[0][:28], len(f), f[5] if len(f) > 6 else "?"))


def set_cookie(idx):
    line = [l.strip() for l in TEST.read_text(encoding="utf-8").splitlines() if l.strip()][idx]
    user, pw, ck = line.split(":", 2)
    outer, txt = load_lines()
    lines = txt.splitlines()
    hit, out = 0, []
    for l in lines:
        f = l.split("\t")
        if len(f) >= 7 and f[5].strip().lower() == ".roblosecurity":
            f[6] = ck
            out.append("\t".join(f))
            hit += 1
        else:
            out.append(l)
    if not hit:
        # the client wipes the line when it rejects a session; put one back
        out = [l for l in lines if l.strip()]
        out.append("#HttpOnly_.roblox.com	TRUE	/	TRUE	0	.ROBLOSECURITY	" + ck)
        hit = 1
        print("no .ROBLOSECURITY line; inserting one")
    shutil.copy2(STORE, str(STORE) + ".bak_inject")
    payload = ("\n".join(out) + "\n").encode("utf-8")
    outer["CookiesData"] = base64.b64encode(protect(payload)).decode()
    STORE.write_text(json.dumps(outer), encoding="utf-8")
    print("account:", user, "| replaced", hit, "cookie line(s) -> store written")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "set":
        set_cookie(int(sys.argv[2]) if len(sys.argv) > 2 else 0)
    else:
        show()
