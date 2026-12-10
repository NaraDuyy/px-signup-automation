import base64
import ctypes
import ctypes.wintypes as w
import json
import os

LOCAL = os.environ.get("LOCALAPPDATA", r"C:\Users\ADMIN\AppData\Local")
DAT = os.path.join(LOCAL, "Roblox", "LocalStorage", "RobloxCookies.dat")
OUT = r"C:\px-signup\cookies"
os.makedirs(OUT, exist_ok=True)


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
print("keys", list(j.keys()), "version", j.get("CookiesVersion"))
plain = dpapi(base64.b64decode(j["CookiesData"]))
print("decrypted_len", len(plain) if plain else None)
if plain:
    txt = plain.decode("utf-8", "replace")
    print("text_head", txt[:200])
    print("has_ROBLOSECURITY", "ROBLOSECURITY" in txt)
    open(os.path.join(OUT, "robloxcookies_plain.json"), "w", encoding="utf-8").write(txt)
    try:
        doc = json.loads(txt)
        def walk(o, path=""):
            if isinstance(o, dict):
                for k, v in o.items():
                    walk(v, path + "/" + str(k))
            elif isinstance(o, list):
                print("list", path, "n", len(o))
                for i, v in enumerate(o[:3]):
                    walk(v, path + "[%d]" % i)
            else:
                s = str(o)
                print("node", path, "type", type(o).__name__, "len", len(s))
        walk(doc)
    except Exception as e:
        print("json_parse", repr(e))
