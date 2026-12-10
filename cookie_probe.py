import base64
import ctypes
import ctypes.wintypes as w
import json
import os
import shutil
import sqlite3
import tempfile

LOCAL = os.environ.get("LOCALAPPDATA", r"C:\Users\ADMIN\AppData\Local")
ROOT = os.path.join(LOCAL, "Roblox")
UA = os.path.join(ROOT, "UniversalApp")


class DATA_BLOB(ctypes.Structure):
    _fields_ = [("cbData", w.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]


def dpapi(blob):
    if not blob:
        return None
    buf = ctypes.create_string_buffer(bytes(blob), len(blob))
    din = DATA_BLOB(len(blob), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char)))
    dout = DATA_BLOB()
    ok = ctypes.windll.crypt32.CryptUnprotectData(
        ctypes.byref(din), None, None, None, None, 0, ctypes.byref(dout)
    )
    if not ok:
        return None
    data = ctypes.string_at(dout.pbData, dout.cbData)
    ctypes.windll.kernel32.LocalFree(dout.pbData)
    return data


print("== RobloxCookies.dat")
p = os.path.join(ROOT, "LocalStorage", "RobloxCookies.dat")
raw = open(p, "rb").read()
print("len", len(raw), "head", raw[:48].hex())
d = dpapi(raw)
print("dpapi_whole", len(d) if d else None)
for off in (0, 8, 16, 32):
    d2 = dpapi(raw[off:])
    if d2:
        print("dpapi_at", off, "len", len(d2), "head", d2[:40])
        break

print("== instance dirs matching the new account")
for name in sorted(os.listdir(os.path.join(UA, "WebView2-instances"))):
    if "Xk9" in name or "xK9" in name:
        print("FOUND", name)

print("== Local State shape (default profile)")
ls = os.path.join(UA, "WebView2", "EBWebView", "Local State")
for cand in [ls, os.path.join(UA, "WebView2-instances", "AceGang129", "EBWebView", "Local State")]:
    if os.path.exists(cand):
        st = json.load(open(cand, encoding="utf-8"))
        oc = st.get("os_crypt", {})
        ek = oc.get("encrypted_key")
        print(cand)
        print("  os_crypt keys:", list(oc.keys()))
        print("  app_bound_encrypted_key:", bool(oc.get("app_bound_encrypted_key")))
        if ek:
            b = base64.b64decode(ek)
            print("  encrypted_key len", len(b), "pfx", b[:5])
            k = dpapi(b[5:] if b[:5] == b"DPAPI" else b)
            print("  dpapi(key)", len(k) if k else None)
    else:
        print("missing", cand)

print("== cookie rows for default profile")
db = os.path.join(UA, "WebView2", "EBWebView", "Default", "Network", "Cookies")
tmp = os.path.join(tempfile.gettempdir(), "c2.db")
shutil.copy2(db, tmp)
con = sqlite3.connect(tmp)
for host, name, ln, pfx, ev in con.execute(
    "select host_key, name, length(encrypted_value), substr(encrypted_value,1,3), encrypted_value from cookies where host_key like '%roblox%'"
):
    print(" ", host, name, ln, pfx.hex())
    print("    blob head", ev[:19].hex())
