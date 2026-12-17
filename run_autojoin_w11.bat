@echo off
set AJ_SERIAL=127.0.0.1:5577
"C:\Program Files\Python313\python.exe" C:\px-signup\autojoin.py --watch >> C:\px-signup\autojoin_w11.log 2>&1
