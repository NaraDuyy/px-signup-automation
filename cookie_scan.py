import base64
import ctypes
import ctypes.wintypes as w
import glob
import json
import os
import shutil
import sqlite3
import sys
import tempfile

LOCAL = os.environ.get("LOCALAPPDATA", r"C:\Users\ADMIN\AppData\Local")
ROOT = os.path.join(LOCAL, "Roblox")
OUTDIR = r"C:\px-signup\cookies"
os.makedirs(OUTDIR, exist_ok=True)


class DATA_BLOB(ctypes.Structure):
    _fields_ = [("cbData", w.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]


def dpapi_unprotect(blob):
    if not blob:
        return None
    buf = ctypes.create_string_buffer(bytes(blob), len(blob))
    din = DATA_BLOB(len(blob), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char)))
    dout = DATA_BLOB()
    if not ctypes.windll.crypt32.CryptUnprotectData(
        ctypes.byref(din), None, None, None, None, 0, ctypes.byref(dout)
    ):
        return None
    n = dout.cbData
    data = ctypes.string_at(dout.pbData, n)
    ctypes.windll.kernel32.LocalFree(dout.pbData)
    return data


def aes_gcm_open(key, blob):
    try:
        from cryptography.hazmat.primitives.ciphers.aead import AESGCM
    except Exception:
        return None
    nonce, ct = blob[:12], blob[12:]
    try:
        return AESGCM(key).decrypt(nonce, ct, None)
    except Exception:
        return None


def state_key(state_path):
    try:
        with open(state_path, "r", encoding="utf-8") as f:
            st = json.load(f)
        enc = base64.b64decode(st["os_crypt"]["encrypted_key"])
    except Exception:
        return None
    if enc.startswith(b"DPAPI"):
        enc = enc[5:]
    return dpapi_unprotect(enc)


def scan_db(db_path):
    res = {"db": db_path, "size": os.path.getsize(db_path) if os.path.exists(db_path) else 0}
    tmp = os.path.join(tempfile.gettempdir(), "cq.db")
    try:
        shutil.copy2(db_path, tmp)
        con = sqlite3.connect(tmp)
        cur = con.cursor()
        cur.execute("select count(*) from cookies")
        res["rows"] = cur.fetchone()[0]
        cur.execute(
            "select host_key, name, length(encrypted_value), substr(encrypted_value,1,3), expires_utc "
            "from cookies where name like '%ROBLOSECURITY%' or host_key like '%roblox%' limit 12"
        )
        res["roblox"] = [
            {"host": r[0], "name": r[1], "len": r[2], "pfx": r[3].hex() if r[3] else "", "exp": r[4]}
            for r in cur.fetchall()
        ]
        cur.execute("select host_key, name, length(encrypted_value) from cookies where name='.ROBLOSECURITY'")
        vals = cur.fetchall()
        key = None
        res["decrypted"] = []
        for host, name, _ln in vals:
            if key is None:
                cand = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(db_path))), "Local State")
                for _ in range(4):
                    if os.path.exists(cand):
                        break
                    cand = os.path.join(os.path.dirname(cand), "Local State")
                key = state_key(cand) if os.path.exists(cand) else None
                res["state"] = cand if os.path.exists(cand) else "none"
            if key is None:
                continue
            cur.execute(
                "select encrypted_value from cookies where host_key=? and name='.ROBLOSECURITY'", (host,)
            )
            ev = cur.fetchone()[0]
            if ev[:3] in (b"v10", b"v11"):
                plain = aes_gcm_open(key, ev[3:])
            elif ev[:3] == b"v20":
                plain = None
                res["appbound"] = True
            else:
                plain = dpapi_unprotect(ev)
            if plain:
                res["decrypted"].append({"host": host, "len": len(plain), "head": plain[:4].decode("latin1")})
                fn = os.path.join(OUTDIR, "probe_" + host.replace(".", "_") + ".txt")
                with open(fn, "wb") as f:
                    f.write(plain)
        con.close()
    except Exception as e:
        res["error"] = repr(e)
    return res


out = []
# 1. legacy dat file
dat = os.path.join(ROOT, "LocalStorage", "RobloxCookies.dat")
if os.path.exists(dat):
    raw = open(dat, "rb").read()
    entry = {"file": dat, "size": len(raw), "head": raw[:16].hex()}
    dec = dpapi_unprotect(raw)
    entry["dpapi_whole"] = len(dec) if dec else None
    if dec:
        txt = dec.decode("latin1", "replace")
        entry["has_cookie"] = "ROBLOSECURITY" in txt
        entry["sample_prefix"] = txt[:24]
    out.append(entry)

# 2. every WebView2 cookie db
dbs = glob.glob(os.path.join(ROOT, "UniversalApp", "**", "Cookies"), recursive=True)
for db in dbs:
    out.append(scan_db(db))

with open(r"C:\px-signup\cookie_scan.json", "w", encoding="utf-8") as f:
    json.dump({"stores": out, "dbs": len(dbs)}, f, indent=1)
print("dbs=%d" % len(dbs))
for e in out:
    if "db" in e:
        print("%s rows=%s roblox=%s dec=%s state=%s appbound=%s err=%s" % (
            e["db"].replace(ROOT, "~"), e.get("rows"), len(e.get("roblox") or []),
            len(e.get("decrypted") or []), e.get("state"), e.get("appbound"), e.get("error")))
    else:
        print("%s size=%s dpapi=%s cookie=%s" % (e["file"].replace(ROOT, "~"), e["size"], e.get("dpapi_whole"), e.get("has_cookie")))
