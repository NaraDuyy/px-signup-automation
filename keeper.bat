@echo off
rem keeps a standing stock of mintable exits (run every 10 min)
cd /d C:\px-signup
"C:\Program Files\Python313\python.exe" -u proxy_keeper.py >> keeper.log 2>&1
