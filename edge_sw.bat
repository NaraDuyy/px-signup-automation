@echo off
cd /d C:\px-signup
set SW_ATTEMPTS=5
set PX_NO_MINT=1
set PYTHONNET_RUNTIME=netfx
"C:\Program Files\Python313\python.exe" -u edge_sw.py > C:\px-signup\edge_sw_out.txt 2>&1
echo EXIT=%ERRORLEVEL% >> C:\px-signup\edge_sw_out.txt
