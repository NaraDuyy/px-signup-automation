@echo off
cd /d C:\px-signup
set WV2_PORT=9299
set WV2_PROFILE=C:\px-signup\wv2_probe
"C:\Program Files\Python313\python.exe" -u webview2_host.py > C:\px-signup\host_probe.log 2>&1
