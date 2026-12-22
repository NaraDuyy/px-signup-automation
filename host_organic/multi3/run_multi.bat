@echo off
cd /d Z:\pw
set PYTHONIOENCODING=utf-8
set PYTHONUNBUFFERED=1
set WV2_CHROME=C:\Users\ADMIN\gc159\Chrome\Application\chrome.exe
set WV2_FAST=1
set WV2_FAST_K=0.1
start "w1" /b cmd /c Z:\pw\w1.bat
ping -n 26 127.0.0.1 >nul
start "w2" /b cmd /c Z:\pw\w2.bat
ping -n 26 127.0.0.1 >nul
start "w3" /b cmd /c Z:\pw\w3.bat
echo MULTI_STARTED >> Z:\logs\wv2_multi.log
:wait
ping -n 20 127.0.0.1 >nul
tasklist /fi "imagename eq python.exe" | find /i "python.exe" >nul && goto wait
echo MULTI_DONE >> Z:\logs\wv2_multi.log
