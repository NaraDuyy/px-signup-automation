@echo off
cd /d C:\px-signup
"C:\Program Files\Python313\python.exe" vp_refill.py 300 600 >> pool_refill.log 2>&1
