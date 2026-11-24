@echo off
rem keeps a standing stock of mintable exits (every 15 min, shortfall only)
rem --want/--max-new are deliberately small: every charged mint is $0.0005 and
rem re-screening a full 24 every 5 min burned ~90% of the solver budget
cd /d C:\px-signup
"C:\Program Files\Python313\python.exe" -u proxy_keeper.py --want 12 --max-new 16 --ttl 120 --budget-s 480 >> keeper.log 2>&1
