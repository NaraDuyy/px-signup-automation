"""Process-level launch: inject .ROBLOSECURITY into the client's own cookie
store (DPAPI-protected RobloxCookies.dat), then start the client on a place URL
so it joins with its own session - no API ticket involved.

Usage: python inject_launch.py <accounts_file> [count] [start]
"""
import base64
import ctypes
import json
import os
import pathlib
import shutil
import subprocess
import sys
import time
from ctypes import wintypes

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
PLACE = "920587237"
COOKIES = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox/LocalStorage/RobloxCookies.dat"
LOGS = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "logs"


class DATA_BLOB(ctypes.Structure):
    _fields_ = [("cbData", wintypes.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]


crypt32 = ctypes.windll.crypt32
kernel32 = ctypes.windll.kernel32


def _blob(data: bytes) -> DATA_BLOB:
    buf = ctypes.create_string_buffer(data, len(data))
    return DATA_BLOB(len(data), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char)))


def unprotect(data: bytes) -> bytes:
    inb, outb = _blob(data), DATA_BLOB()
    if not crypt32.CryptUnprotectData(ctypes.byref(inb), None, None, None, None, 0, ctypes.byref(outb)):
        raise OSError(f"unprotect failed {ctypes.GetLastError()}")
    out = ctypes.string_at(outb.pbData, outb.cbData)
    kernel32.LocalFree(outb.pbData)
    return out


def protect(data: bytes) -> bytes:
    inb, outb = _blob(data), DATA_BLOB()
    if not crypt32.CryptProtectData(ctypes.byref(inb), None, None, None, None, 0, ctypes.byref(outb)):
        raise OSError(f"protect failed {ctypes.GetLastError()}")
    out = ctypes.string_at(outb.pbData, outb.cbData)
    kernel32.LocalFree(outb.pbData)
    return out


def read_store():
    doc = json.loads(COOKIES.read_text(encoding="utf-8"))
    plain = unprotect(base64.b64decode(doc["CookiesData"])).decode("utf-8", "replace")
    return doc, plain


def write_store(doc, plain):
    doc = dict(doc)
    doc["CookiesData"] = base64.b64encode(protect(plain.encode("utf-8"))).decode()
    COOKIES.write_text(json.dumps(doc), encoding="utf-8")


def inject(cookie):
    doc, plain = read_store()
    shutil.copy2(COOKIES, str(COOKIES) + ".bak_inject3")
    lines = [l for l in plain.splitlines() if "\t.ROBLOSECURITY\t" not in l]
    lines.append(f"#HttpOnly_.roblox.com\tTRUE\t/\tFALSE\t0\t.ROBLOSECURITY\t{cookie}")
    write_store(doc, "\n".join(lines) + "\n")
    return len(lines)


def kill_client():
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Get-Process RobloxPlayerBeta,RobloxPlayerInstaller -ErrorAction SilentlyContinue | Stop-Process -Force"],
                   capture_output=True)
    time.sleep(2)


def exe():
    roots = [pathlib.Path(r"C:/Program Files/Roblox/Versions"),
             pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"]
    c = []
    for r in roots:
        c += list(r.glob("version-*/RobloxPlayerBeta.exe"))
    c.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return c[0]


def verdict(since):
    f = [x for x in LOGS.glob("*_Player_*.log") if "Installer" not in x.name]
    f.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    if not f:
        return None
    try:
        txt = f[0].read_text(encoding="utf-8", errors="replace")
    except Exception:
        return None
    body = "\n".join(l for l in txt.splitlines() if l[:19] >= since[:19])
    for k, v in (("game_join_loadtime", "joined"), ("challengeInvalidated", "captcha_rejected"),
                 ("challengedByGcs", "challenged"), ("authentication", "auth_error")):
        if k in body:
            return v
    return None


URLS = [
    f"roblox://placeId={PLACE}",
    f"roblox://experiences/start?placeId={PLACE}",
    f"https://www.roblox.com/games/{PLACE}/",
]


def main():
    src = pathlib.Path(sys.argv[1])
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    start = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    rows = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()]
    for line in rows[start:start + count]:
        user, pwd, ck = line.split(":", 2)
        print(f"=== {user[:14]} ===", flush=True)
        kill_client()
        try:
            n = inject(ck)
            print(f"  injected; store lines={n}", flush=True)
        except Exception as e:
            print("  inject failed:", type(e).__name__, str(e)[:90], flush=True)
            continue
        since = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime())
        for url in URLS:
            kill_client()
            try:
                subprocess.Popen([str(exe()), url])
            except Exception as e:
                print("  launch failed:", e, flush=True)
                continue
            res = None
            for _ in range(15):
                time.sleep(2)
                res = verdict(since)
                if res in ("joined", "challenged", "captcha_rejected"):
                    break
            print(f"  {url} -> {res or 'no_verdict'}", flush=True)
            if res == "joined":
                break


if __name__ == "__main__":
    main()
