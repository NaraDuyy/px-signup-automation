@echo off
cd /d C:\px-signup
set PX_NO_MINT=1
set WV2_CLEAR_STATE=0
set ATTEMPT_DEADLINE=120
set POOL_PROVIDER=vaultproxies
set RESIDENTIAL_ONLY=0
set WV2_TEMPLATE=C:\px-signup\tpl\EBWebView
"C:\Program Files\Python313\python.exe" -u run_cdp_live.py --windows 24 --stagger 5
