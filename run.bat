@echo off
setlocal
cd /d "%~dp0"
set "PY=C:\Users\ADMIN\AppData\Local\Programs\Python\Python313\python.exe"
if not exist "%PY%" set "PY=py -3"

if not "%~1"=="" goto arg

:menu
cls
echo ============================================
echo   PX Signup Pipeline
echo ============================================
echo   1. Full cycle  (signup 2 + submit + poll)
echo   2. Signup batch (choose count)
echo   3. Bridge submit (region US)
echo   4. Bridge poll  (+ getcookie fallback)
echo   5. Pipeline status
echo   6. Proxy health check
echo   0. Exit
echo ============================================
set /p "choice=Select: "
if "%choice%"=="1" goto cycle
if "%choice%"=="2" goto signup
if "%choice%"=="3" goto submit
if "%choice%"=="4" goto poll
if "%choice%"=="5" goto status
if "%choice%"=="6" goto proxy
if "%choice%"=="0" exit /b 0
goto menu

:arg
if /i "%~1"=="cycle"  goto cycle
if /i "%~1"=="signup" goto signup
if /i "%~1"=="submit" goto submit
if /i "%~1"=="poll"   goto poll
if /i "%~1"=="status" goto status
if /i "%~1"=="proxy"  goto proxy
goto menu

:cycle
echo.
echo [1/3] signup batch...
"%PY%" -u run_signup_batch.py --count 2
echo.
echo [2/3] bridge submit (US)...
"%PY%" -u run_bridge_batch.py --submit --region US
echo.
echo [3/3] bridge poll...
"%PY%" -u run_bridge_batch.py --poll --fallback-getcookie
echo.
pause
goto end

:signup
set /p "n=How many accounts? [3]: "
if "%n%"=="" set "n=3"
"%PY%" -u run_signup_batch.py --count %n%
pause
goto end

:submit
"%PY%" -u run_bridge_batch.py --submit --region US
pause
goto end

:poll
"%PY%" -u run_bridge_batch.py --poll --fallback-getcookie
pause
goto end

:status
"%PY%" -u run_bridge_batch.py --status
pause
goto end

:proxy
"%PY%" -u proxy_health.py
pause
goto end

:end
endlocal
