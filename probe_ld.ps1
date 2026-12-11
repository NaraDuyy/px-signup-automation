$ErrorActionPreference = 'SilentlyContinue'
"--- LDPlayer installs ---"
$cands = @('C:\LDPlayer','C:\LDPlayer\LDPlayer9','C:\LDPlayer\LDPlayer64','D:\LDPlayer','C:\Program Files\LDPlayer','C:\Program Files (x86)\LDPlayer','C:\ChangZhi','C:\XuanZhi')
foreach ($c in $cands) { if (Test-Path $c) { "FOUND $c" } }
Get-ChildItem 'C:\','D:\' -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'LD|ldplayer|XuanZhi|ChangZhi' } | ForEach-Object { "DIR " + $_.FullName }
"--- ldconsole / dnplayer ---"
$exes = Get-ChildItem 'C:\','D:\' -Recurse -Depth 3 -Include 'ldconsole.exe','dnplayer.exe','adb.exe' -ErrorAction SilentlyContinue | Select-Object -First 12
$exes | ForEach-Object { "  " + $_.FullName }
"--- disk ---"
Get-PSDrive C,D -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.Name + ": free=" + [math]::Round($_.Free/1GB,1) + "GB used=" + [math]::Round($_.Used/1GB,1) + "GB" }
"--- hyperv / virtualization ---"
"hypervisor_present=" + (Get-CimInstance Win32_ComputerSystem).HypervisorPresent
"vt_firmware=" + (Get-CimInstance Win32_Processor | Select-Object -First 1).VirtualizationFirmwareEnabled
"--- internet ---"
try { $r = Invoke-WebRequest -Uri 'https://www.google.com' -UseBasicParsing -TimeoutSec 10 -Proxy 'http://127.0.0.1:8898'; "google=" + $r.StatusCode } catch { "google_err=" + $_.Exception.Message }
"--- adb ---"
(Get-Command adb -ErrorAction SilentlyContinue).Source
