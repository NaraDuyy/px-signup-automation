@echo off
cd /d C:\px-signup
set WV2_START_URL=about:blank
set WV2_PROFILE=C:\px-signup\_t1
set WV2_PORT=9999
start "" /b "C:\Program Files\Python313\python.exe" -u webview2_host.py > _t1.log 2>&1
ping -n 13 127.0.0.1 >nul
type _t1.log
