param([string]$U, [string]$P, [int]$Sess = 1)
$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$log = 'C:\px-signup\ld_signup.log'
New-Item -ItemType Directory -Force -Path 'C:\px-signup\shots' | Out-Null
function L($m) { $t = (Get-Date).ToString('HH:mm:ss'); Add-Content $log ("$t $U $m"); Write-Output "  $t $m" }

L "=== start session=$Sess ==="
Set-Content 'C:\px-signup\relay_select.txt' $Sess -Encoding ASCII
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'relay_aw' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 2
$cmd = 'cmd.exe /c ""C:\Program Files\Python313\python.exe" "C:\px-signup\relay_aw.py" >> C:\px-signup\relay.out 2>&1"'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\px-signup' } | Out-Null
Start-Sleep -Seconds 4
$ip = ''
for ($i = 0; $i -lt 3 -and -not $ip; $i++) {
    $ip = (& curl.exe -s --max-time 15 -x http://127.0.0.1:18080 https://api.ipify.org 2>$null) -join ''
    if (-not $ip) { Start-Sleep -Seconds 3 }
}
L "exit=$ip"
if (-not $ip) { L "RELAY_DEAD"; exit 2 }

(& $a connect $d) | Out-Null
$c = (& $a -s $d shell pm clear com.roblox.client) -join ''
L "pm_clear=$c"
(& $a -s $d shell settings put global http_proxy '172.168.1.228:18080') | Out-Null

(& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1) | Out-Null
$ready = $false
for ($i = 0; $i -lt 26; $i++) {
    Start-Sleep -Seconds 5
    $r = (& $a -s $d logcat -d -t 150 | Select-String 'onAppReady' | Select-Object -Last 1)
    if ($r) { $ready = $true; break }
}
L "landing_ready=$ready"
Start-Sleep -Seconds 6

L "tap create"
(& $a -s $d shell input tap 640 426) | Out-Null
Start-Sleep -Seconds 6
L "terms continue"
(& $a -s $d shell input swipe 640 400 640 400 900) | Out-Null
Start-Sleep -Seconds 8
L "wheel"
(& $a -s $d shell input swipe 370 300 370 240 700) | Out-Null; Start-Sleep -Milliseconds 400
(& $a -s $d shell input swipe 950 300 950 240 700) | Out-Null; Start-Sleep -Milliseconds 400
for ($i = 1; $i -le 12; $i++) { (& $a -s $d shell input swipe 950 400 950 620 700) | Out-Null; Start-Sleep -Milliseconds 350 }
Start-Sleep -Seconds 2
(& $a -s $d shell input swipe 640 510 640 510 900) | Out-Null
Start-Sleep -Seconds 5
L "username $U"
(& $a -s $d shell input swipe 640 524 640 524 800) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell input text $U) | Out-Null
Start-Sleep -Seconds 1
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input swipe 640 620 640 260 450) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/st1.png) | Out-Null
(& $a -s $d pull /sdcard/st1.png ("C:\px-signup\shots\" + $U + "_1.png")) | Out-Null
L "tap continue"
(& $a -s $d shell input swipe 640 400 640 400 900) | Out-Null

$ok = $false
for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 4
    $r = (& $a -s $d logcat -d -t 250 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1)
    if ($r) { $ok = $true; break }
}
L "signup_ok=$ok"
if (-not $ok) {
    (& $a -s $d shell screencap -p /sdcard/st2.png) | Out-Null
    (& $a -s $d pull /sdcard/st2.png ("C:\px-signup\shots\" + $U + "_FAIL.png")) | Out-Null
    L "attempt_failed"
    exit 3
}

Start-Sleep -Seconds 4
L "password step"
(& $a -s $d shell input swipe 640 371 640 371 800) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $P) | Out-Null
Start-Sleep -Seconds 1
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell input swipe 640 584 640 584 900) | Out-Null
Start-Sleep -Seconds 12
(& $a -s $d shell screencap -p /sdcard/st3.png) | Out-Null
(& $a -s $d pull /sdcard/st3.png ("C:\px-signup\shots\" + $U + "_home.png")) | Out-Null

Remove-Item 'C:\px-signup\awdata' -Recurse -Force
(& $a -s $d pull /data/data/com.roblox.client/app_webview 'C:\px-signup\awdata' 2>&1) | Out-Null
$h = (& 'C:\Program Files\Python313\python.exe' 'C:\px-signup\ld_harvest.py' $U 2>&1) -join ' '
L "harvest=$h"

$v = (& curl.exe -s --max-time 20 ("https://users.roblox.com/v1/users/search?keyword=" + $U + "&limit=10") 2>$null) -join ''
if ($v -match ('"name":"' + $U + '"')) { L "VERIFIED_IN_API" } else { L "API_MISS: " + $v.Substring(0, [Math]::Min(120, $v.Length)) }
Add-Content 'C:\px-signup\ld_accounts.txt' ($U + ':' + $P)
L "=== done ==="
