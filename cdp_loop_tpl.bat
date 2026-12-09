@echo off
cd /d C:\px-signup
set PX_NO_MINT=1
set WV2_CLEAR_STATE=0
set ATTEMPT_DEADLINE=120
set POOL_PROVIDER=vaultproxies
set RESIDENTIAL_ONLY=0
set WV2_TEMPLATE=C:\Users\ADMIN\AppData\Local\Roblox\UniversalApp\WebView2-instances\ultraHudson24Phoenix\EBWebView
"C:\Program Files\Python313\python.exe" -u run_cdp_live.py --windows 6 --stagger 5
