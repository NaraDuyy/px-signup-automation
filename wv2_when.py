"""When did the WebView2 runtime folders land / when was the engine last updated?"""
import glob
import os
import time

base = r"C:\Program Files (x86)\Microsoft\EdgeWebView\Application"
for d in sorted(os.listdir(base)):
    p = os.path.join(base, d)
    if os.path.isdir(p):
        st = os.stat(p)
        print(f"  {d:16s} created={time.strftime('%m-%d %H:%M', time.localtime(st.st_ctime))}"
              f" modified={time.strftime('%m-%d %H:%M', time.localtime(st.st_mtime))}")

for pat in (r"C:\ProgramData\Microsoft\EdgeUpdate\Log\*.log",):
    for f in sorted(glob.glob(pat))[:4]:
        st = os.stat(f)
        print(f"  log {os.path.basename(f)} modified={time.strftime('%m-%d %H:%M', time.localtime(st.st_mtime))}")

# the newest exe inside each version folder gives the real install time
for d in sorted(os.listdir(base)):
    exe = os.path.join(base, d, "msedgewebview2.exe")
    if os.path.isfile(exe):
        st = os.stat(exe)
        print(f"  exe {d:16s} mtime={time.strftime('%m-%d %H:%M', time.localtime(st.st_mtime))}")
