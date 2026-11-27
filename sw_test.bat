@echo off
cd /d C:\px-signup
set SW_ATTEMPTS=5
set PX_NO_MINT=1
set PYTHONNET_RUNTIME=netfx
"C:\Program Files\Python313\python.exe" -u test_sw.py > C:\px-signup\sw_test_out.txt 2>&1
echo EXIT=%ERRORLEVEL% >> C:\px-signup\sw_test_out.txt
