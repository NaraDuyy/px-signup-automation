@echo off
cd /d C:\px-signup
set CDP_BOOT_DEADLINE=150
set POOL_PROVIDER=vaultproxies
set PX_NO_MINT=
set CDP_BOOT_DEADLINE=150
set NO_PROXY=127.0.0.1,localhost
set no_proxy=127.0.0.1,localhost
"C:\Program Files\Python313\python.exe" -u run_cdp_live.py --windows 6 --stagger 4 >> C:\px-signup\cdp_minttest.log 2>&1
