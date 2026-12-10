import base64
import ctypes
import ctypes.wintypes as w
import json
import os
import ssl
import sys
import time
import urllib.request
import urllib.error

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


def read_jar():
    j = json.load(open(DAT, "r", encoding="utf-8"))
    return dpapi(base64.b64decode(j["CookiesData"])).decode("utf-8", "replace")


def parse(txt):
    jar = {}
    for line in txt.splitlines():
        if not line.strip():
            continue
        http_only = line.startswith("#HttpOnly_")
        body = line[len("#HttpOnly_"):] if http_only else line
        if body.startswith("#"):
            continue
        f = body.split("\t")
        if len(f) < 7:
            continue
        jar[(f[0], f[5])] = f[6]
    return jar


txt = read_jar()
jar = parse(txt)
print("jar_entries", len(jar))
names = sorted({k[1] for k in jar})
print("cookie_names", names)

sec = jar.get((".roblox.com", ".ROBLOSECURITY"))
if not sec:
    print("NO_AUTH_COOKIE")
    sys.exit(1)
print("auth_len", len(sec))

# who is this?
ctx = ssl.create_default_context()
req = urllib.request.Request(
    "https://users.roblox.com/v1/users/authenticated",
    headers={
        "Cookie": ".ROBLOSECURITY=" + sec,
        "User-Agent": "Roblox/WinInet",
        "Accept": "application/json",
    },
)
who = "unknown"
try:
    with urllib.request.urlopen(req, timeout=25, context=ctx) as r:
        body = r.read().decode("utf-8", "replace")
        print("auth_code", r.status, body[:300])
        try:
            who = json.loads(body).get("name") or "unknown"
        except Exception:
            who = "unknown"
except urllib.error.HTTPError as e:
    print("auth_code", e.code, e.read()[:200])
except Exception as e:
    print("auth_err", repr(e))

stamp = time.strftime("%Y%m%d_%H%M%S")
fn = os.path.join(OUT, "%s_%s.txt" % (stamp, who))
with open(fn, "w", encoding="ascii") as f:
    f.write(sec)
print("wrote", fn, os.path.getsize(fn))

# also keep a full netscape jar copy for reuse
with open(os.path.join(OUT, "%s_%s.jar.txt" % (stamp, who)), "w", encoding="utf-8") as f:
    f.write(txt)
print("who", who)
