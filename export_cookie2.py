import base64
import ctypes
import ctypes.wintypes as w
import json
import os
import re
import ssl
import sys
import time
import urllib.error
import urllib.request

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


def jar_from_dat(path=DAT):
    j = json.load(open(path, "r", encoding="utf-8"))
    plain = dpapi(base64.b64decode(j["CookiesData"]))
    if plain is None:
        raise RuntimeError("dpapi failed")
    txt = plain.decode("latin1")
    jar = {}
    for chunk in re.split(r";\s*(?=#HttpOnly_|\S+\.\S+\t)", txt):
        chunk = chunk.strip().rstrip(";").strip()
        if not chunk:
            continue
        hdr = chunk.startswith("#HttpOnly_")
        body = chunk[len("#HttpOnly_"):] if hdr else chunk
        f = body.split("\t")
        if len(f) >= 7:
            jar[(f[0], f[5])] = f[6]
    return jar, os.path.getmtime(path)


def whoami(token, proxy=None):
    opener = urllib.request.build_opener()
    if proxy:
        opener = urllib.request.build_opener(
            urllib.request.ProxyHandler({"https": proxy, "http": proxy})
        )
    req = urllib.request.Request(
        "https://users.roblox.com/v1/users/authenticated",
        headers={
            "Cookie": ".ROBLOSECURITY=" + token,
            "User-Agent": "Roblox/WinInet",
            "Accept": "application/json",
        },
    )
    try:
        with opener.open(req, timeout=25) as r:
            return r.status, r.read().decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        return e.code, e.read()[:200].decode("latin1")
    except Exception as e:
        return 0, repr(e)


jar, mtime = jar_from_dat()
names = sorted({k[1] for k in jar})
print("jar_entries", len(jar))
print("names", names)
print("dat_mtime", time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(mtime)))

tok = jar.get((".roblox.com", ".ROBLOSECURITY"))
if not tok:
    print("NO_AUTH_COOKIE")
    sys.exit(1)
print("token_len", len(tok))

code, body = whoami(tok)
print("direct", code, body[:200])
name = "unknown"
if code == 200:
    name = json.loads(body).get("name", "unknown")
else:
    code2, body2 = whoami(tok, proxy="http://127.0.0.1:8888")
    print("via_fwd", code2, body2[:200])
    if code2 == 200:
        name = json.loads(body2).get("name", "unknown")

stamp = time.strftime("%Y%m%d_%H%M%S")
fn = os.path.join(OUT, "%s_%s.txt" % (stamp, name))
with open(fn, "w", encoding="ascii") as f:
    f.write(tok)
print("wrote", fn, os.path.getsize(fn))
print("who", name)
