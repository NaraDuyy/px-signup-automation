@echo off
set AJ_SERIAL=127.0.0.1:5579
"C:\Program Files\Python313\python.exe" C:\px-signup\autojoin.py --watch >> C:\px-signup\autojoin_w12.log 2>&1
