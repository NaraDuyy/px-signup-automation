@echo off
set POOL_PROVIDER=vaultproxies
set RESIDENTIAL_ONLY=0
cd /d C:\px-signup
set BONEVN_GETCOOKIE=0
set PX_NO_MINT=1
set FAITHFUL_INPUT=0
set FAITHFUL_SELECTS=0
set PYTHONNET_RUNTIME=netfx
:loop
set WV2_CLEAR_CACHE=0
set BLOCK_ADS=1
set PROFILE_WIPE_EVERY=100
set ATTEMPT_DEADLINE=130
set COOKIE_WAIT=30
set CDP_BOOT_DEADLINE=75
"C:\Program Files\Python313\python.exe" -u run_cdp_live.py --windows 24 --stagger 4 >> cdp_live.log 2>&1
rem no console under WMI, so `timeout` would fail instantly and spin the loop
ping -n 16 127.0.0.1 >nul
goto loop
