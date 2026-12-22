"""host_os_run.py - run the wv2_os_cft OS-level Roblox journey with the HOST's normal
Chrome (Google Chrome 159, real GPU) against a local authproxy relay.

Purpose: control experiment on the working baseline. Deep-link /createaccount with
OS input. Env HOST_SW=1 adds SwiftShader flags (WebGL renderer swap only).
"""
import ctypes
import os
import sys
from ctypes import wintypes

HERE = r"C:\VMs\WV2\stage\pw"
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import wv2_auto as A  # noqa: E402

A.HERE = HERE
A.LOG_DIR = os.path.join(r"C:\VMs\WV2\stage\logs", "hostauto")
A.JSONL_PATH = os.path.join(r"C:\VMs\WV2\stage\logs", "wv2_host.jsonl")
A.PROXY_FILE = os.path.join(HERE, "proxies_wv2.txt")

import wv2_os_cft as C  # noqa: E402

C.HERE = HERE
C.CFT = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
C.PROF_ROOT = r"C:\Users\ADMIN\wv2prof\hso"
C.WIN_W, C.WIN_H = 1280, 900
C.CDP_PORT = 9225
C.RELAY_PORT = 8916
SUF = "_sw" if os.environ.get("HOST_SW") == "1" else ""
C.OS_JSONL = os.path.join(r"C:\VMs\WV2\stage\logs", "wv2_host_os%s.jsonl" % SUF)
C.OS_SHOTS = os.path.join(r"C:\VMs\WV2\stage\logs", "hostoss")
C.EXTRA_FLAGS = (["--use-angle=swiftshader", "--enable-unsafe-swiftshader"]
                 if os.environ.get("HOST_SW") == "1" else [])

user32 = ctypes.windll.user32
user32.EnumWindows.argtypes = [C.ENUMPROC, wintypes.LPARAM]


def _chrome_windows():
    out = []

    def cb(h, l):
        if user32.IsWindowVisible(h):
            c = ctypes.create_unicode_buffer(128)
            user32.GetClassNameW(h, c, 128)
            if c.value == "Chrome_WidgetWin_1":
                b = ctypes.create_unicode_buffer(256)
                user32.GetWindowTextW(h, b, 256)
                r = wintypes.RECT()
                user32.GetWindowRect(h, ctypes.byref(r))
                if b.value.strip() and (r.right - r.left) > 1000:
                    out.append(h)
        return True

    user32.EnumWindows(C.ENUMPROC(cb), 0)
    return out


C.chrome_windows = _chrome_windows

if __name__ == "__main__":
    C.main()
