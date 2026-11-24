@echo off
rem change-gated import: zero API calls when nothing new (see import_if_new.py).
rem fill-idle every 4 h, not hourly: moving accounts onto the rental restarts the
rem account group and disconnects everything already farming (measured: running
rem 113 -> 92 after one hourly wave).
cd /d C:\px-signup
"C:\Program Files\Python313\python.exe" -u import_if_new.py --import-if-new --fill-idle-every 240 --revive-every 60 >> import.log 2>&1
