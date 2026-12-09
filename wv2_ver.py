"""Installed WebView2 runtime version(s) on this host."""
import glob
import os
import winreg

KEY = r"SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}"
for hive, path in ((winreg.HKEY_LOCAL_MACHINE, KEY),
                   (winreg.HKEY_CURRENT_USER, KEY.replace("WOW6432Node\\", ""))):
    try:
        with winreg.OpenKey(hive, path) as k:
            print("reg pv:", winreg.QueryValueEx(k, "pv")[0], "(hive", hive, ")")
    except Exception as exc:
        print("reg miss:", type(exc).__name__)

for base in (r"C:\Program Files (x86)\Microsoft\EdgeWebView\Application",
             os.path.expandvars(r"%LOCALAPPDATA%\Microsoft\EdgeWebView\Application")):
    if os.path.isdir(base):
        print("dir:", base, sorted(os.listdir(base))[:6])
