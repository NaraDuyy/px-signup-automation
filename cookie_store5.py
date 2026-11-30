"""Inject .ROBLOSECURITY into the client cookie store, correctly.

Store format (verified against a real store):
  JSON {"CookiesVersion":"1","CookiesData":"<base64 DPAPI blob>"}
  blob = records joined by "; ", each record 7 TAB fields:
    #HttpOnly_.roblox.com  TRUE  /  FALSE  0  <name>  <value>

The client keeps no .ROBLOSECURITY record while logged out, so this upserts one.

    python cookie_store5.py show
    python cookie_store5.py set <account_index>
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
SEP = "; "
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


def load_records():
    outer = json.loads(STORE.read_text(encoding="utf-8", errors="replace"))
    txt = unprotect(base64.b64decode(outer["CookiesData"])).decode("utf-8", "replace")
    return outer, [r for r in txt.split(SEP) if r.strip()]


def show():
    outer, recs = load_records()
    print("records:", len(recs), "| version:", outer.get("CookiesVersion"))
    for r in recs:
        f = r.split("\t")
        print("  %-8s %-20s vlen=%d flags=%s" %
              (f[0][:8], f[5] if len(f) > 5 else "?", len(f[6]) if len(f) > 6 else 0,
               f[1:4]))


def set_cookie(idx):
    line = [l.strip() for l in TEST.read_text(encoding="utf-8").splitlines() if l.strip()][idx]
    user, pw, ck = line.split(":", 2)
    outer, recs = load_records()
    kept = [r for r in recs if not (len(r.split("\t")) > 5 and
                                    r.split("\t")[5].strip().lower() == ".roblosecurity")]
    new = "#HttpOnly_.roblox.com\tTRUE\t/\tFALSE\t0\t.ROBLOSECURITY\t" + ck
    recs_out = kept + [new]
    shutil.copy2(STORE, str(STORE) + ".bak_inject2")
    blob = (SEP.join(recs_out)).encode("utf-8")
    outer["CookiesData"] = base64.b64encode(protect(blob)).decode()
    STORE.write_text(json.dumps(outer), encoding="utf-8")
    print("account:", user, "| records:", len(recs), "->", len(recs_out),
          "| .ROBLOSECURITY upserted")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "set":
        set_cookie(int(sys.argv[2]) if len(sys.argv) > 2 else 0)
    else:
        show()
