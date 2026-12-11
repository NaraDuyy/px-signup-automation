$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- existing instances ---"
& "$ld\ldconsole.exe" list2
"--- add rb1 ---"
& "$ld\ldconsole.exe" add --name rb1
"--- list2 after add ---"
& "$ld\ldconsole.exe" list2
"--- internet direct ---"
try { $r = Invoke-WebRequest -Uri 'https://www.roblox.com' -UseBasicParsing -TimeoutSec 12; "roblox_direct=" + $r.StatusCode } catch { "roblox_direct_err=" + $_.Exception.Message }
"--- launch rb1 ---"
& "$ld\ldconsole.exe" launch --name rb1
Start-Sleep -Seconds 45
"--- list2 after launch ---"
& "$ld\ldconsole.exe" list2
"--- adb devices ---"
& "$ld\adb.exe" devices
"--- try connect common ports ---"
foreach ($p in 5555,5556,5557,5558,5559,5565) { $o = & "$ld\adb.exe" connect "127.0.0.1:$p" 2>&1; "  $p -> $o" }
"--- adb devices again ---"
& "$ld\adb.exe" devices
