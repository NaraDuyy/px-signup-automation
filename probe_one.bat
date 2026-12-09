@echo off
cd /d C:\px-signup
set WV2_START_URL=
set WV2_PROFILE=%TEMP%\_probe_prof
set WV2_PORT=9999
set STEALTH_CDP=1
set STEALTH_SEED=777
set PX_NO_MINT=1
set WV2_CLEAR_CACHE=0
set BLOCK_ADS=1
set RENDER_WAIT=45
start "" /b "C:\Program Files\Python313\python.exe" -u webview2_host.py > _probe_host.log 2>&1
ping -n 7 127.0.0.1 >nul
"C:\Program Files\Python313\python.exe" -u probe_ts.py > _probe_drv.log 2>&1
echo === HOST ===
type _probe_host.log
echo === DRIVER ===
type _probe_drv.log
