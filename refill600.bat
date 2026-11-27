@echo off
cd /d C:\px-signup
"C:\Program Files\Python313\python.exe" -u vp_refill.py 80 600 >> C:\px-signup\pool_refill.log 2>&1
