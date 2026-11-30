"""Inject .ROBLOSECURITY into the client's embedded WebView2 cookie DB.

WebView2 encrypts cookie values with AES-256-GCM, key wrapped by DPAPI in
EBWebView/Local State. Modern Chromium prefixes the plaintext with
SHA256(host_key) once the DB schema version is high enough, so we detect that
from an existing cookie instead of assuming.

    python webview_cookie.py probe
    python webview_cookie.py set <account_index>
"""
import base64
import ctypes
import ctypes.wintypes as wt
import hashlib
import json
import pathlib
import shutil
import sqlite3
import sys
import time

from cryptography.hazmat.primitives.ciphers.aead import AESGCM

BASE = pathlib.Path(r"C:\Users\ADMIN\AppData\Local\Roblox\UniversalApp\WebView2\EBWebView")
DB = BASE / "Default" / "Network" / "Cookies"
LOCAL_STATE = BASE / "Local State"
TEST = pathlib.Path(r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado"
                    r"\captcha_v2_accounts_2026_11_28.txt")
crypt32 = ctypes.windll.crypt32
kernel32 = ctypes.windll.kernel32


class DATA_BLOB(ctypes.Structure):
    _fields_ = [("cbData", wt.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]


def _blob(data: bytes) -> DATA_BLOB:
    buf = ctypes.create_string_buffer(data, len(data))
    return DATA_BLOB(len(data), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char)))


def dpapi_unprotect(data: bytes) -> bytes:
    pin, pout = _blob(data), DATA_BLOB()
    if not crypt32.CryptUnprotectData(ctypes.byref(pin), None, None, None, None, 0,
                                      ctypes.byref(pout)):
        raise OSError("DPAPI failed %d" % kernel32.GetLastError())
    out = ctypes.string_at(pout.pbData, pout.cbData)
    kernel32.LocalFree(pout.pbData)
    return out


def master_key() -> bytes:
    j = json.loads(LOCAL_STATE.read_text(encoding="utf-8", errors="replace"))
    raw = base64.b64decode(j["os_crypt"]["encrypted_key"])
    if raw[:5] == b"DPAPI":
        raw = raw[5:]
    return dpapi_unprotect(raw)


def decrypt(blob: bytes, key: bytes) -> bytes:
    if blob[:3] in (b"v10", b"v11"):
        nonce, ct = blob[3:15], blob[15:]
        return AESGCM(key).decrypt(nonce, ct, None)
    if blob[:3] == b"v20":
        raise SystemExit("v20 app-bound cookie encryption not supported here")
    return blob


def encrypt(value: bytes, key: bytes) -> bytes:
    nonce = __import__("os").urandom(12)
    return b"v10" + nonce + AESGCM(key).encrypt(nonce, value, None)


def open_db(write=False):
    target = DB if write else pathlib.Path("cookies_copy2.db")
    if not write:
        shutil.copy2(DB, target)
    con = sqlite3.connect(target)
    return con


def probe():
    key = master_key()
    con = open_db()
    rows = con.execute("select host_key, name, encrypted_value, length(value) "
                       "from cookies where host_key like '%roblox%' limit 6").fetchall()
    print("key len:", len(key), "| roblox rows:", len(rows))
    for host, name, enc, vlen in rows:
        try:
            pt = decrypt(enc, key)
            hp = hashlib.sha256(host.encode()).digest()
            pref = "sha256(host)" if pt[:32] == hp else "raw"
            body = pt[32:] if pt[:32] == hp else pt
            print("  %-22s %-18s plain=%-11s len=%d body_len=%d"
                  % (host, name, pref, len(pt), len(body)))
        except Exception as e:
            print("  %-22s %-18s DECRYPT %s" % (host, name, type(e).__name__))


def set_cookie(idx):
    line = [l.strip() for l in TEST.read_text(encoding="utf-8").splitlines() if l.strip()][idx]
    user, pw, ck = line.split(":", 2)
    key = master_key()
    con = open_db(write=True)
    host = ".roblox.com"
    now = int((time.time() + 11644473600) * 1_000_000)     # chrome epoch (us)
    expires = now + 30 * 24 * 3600 * 1_000_000

    # learn the prefix convention from an existing cookie for this host
    prefixed = True
    row = con.execute("select host_key, encrypted_value from cookies "
                      "where host_key=? and length(encrypted_value)>40 limit 1",
                      (host,)).fetchone()
    if row:
        pt = decrypt(row[1], key)
        prefixed = pt[:32] == hashlib.sha256(row[0].encode()).digest()

    plain = (hashlib.sha256(host.encode()).digest() if prefixed else b"") + ck.encode()
    enc = encrypt(plain, key)

    cur = con.execute("select count(*) from cookies where host_key=? and name='.ROBLOSECURITY'",
                      (host,)).fetchone()[0]
    if cur:
        con.execute("update cookies set encrypted_value=?, value='', expires_utc=?, "
                    "has_expires=1, is_persistent=1, last_update_utc=? "
                    "where host_key=? and name='.ROBLOSECURITY'",
                    (enc, expires, now, host))
    else:
        con.execute("insert into cookies (creation_utc, host_key, top_frame_site_key, name, "
                    "value, encrypted_value, path, expires_utc, is_secure, is_httponly, "
                    "last_access_utc, has_expires, is_persistent, priority, samesite, "
                    "source_scheme, source_port, last_update_utc, source_type, "
                    "has_cross_site_ancestor) "
                    "values (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                    (now, host, "", ".ROBLOSECURITY", "", enc, "/", expires, 1, 1,
                     now, 1, 1, 1, -1, 2, 443, now, 0, 0))
    con.commit()
    print("account:", user, "| prefix:", "sha256(host)" if prefixed else "raw",
          "| rows now:", con.execute("select count(*) from cookies where host_key=?",
                                     (host,)).fetchone()[0])
    con.close()


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "set":
        set_cookie(int(sys.argv[2]) if len(sys.argv) > 2 else 0)
    else:
        probe()
