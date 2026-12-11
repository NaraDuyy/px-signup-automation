param([string]$U, [string]$P, [string]$Sess = '1', [string]$Adb = '127.0.0.1:5559', [int]$ProxyPort = 18080, [switch]$Rotate, [string]$Up = '')
$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = $Adb
$log = 'C:\px-signup\ld_signup.log'
New-Item -ItemType Directory -Force -Path 'C:\px-signup\shots' | Out-Null
function L($m) { $t = (Get-Date).ToString('HH:mm:ss'); Add-Content $log ("$t $U $m"); Write-Output "  $t $m" }
function ShotSize($tag) {
    (& $a -s $d shell screencap -p "/sdcard/$tag.png") | Out-Null
    (& $a -s $d pull "/sdcard/$tag.png" ("C:\px-signup\shots\" + $tag + ".png")) 2>&1 | Out-Null
    $p = "C:\px-signup\shots\$tag.png"
    if (Test-Path $p) { return (Get-Item $p).Length } else { return 0 }
}
function PressUntil($x, $y, $dur, $tag, $max) {
    $before = ShotSize ($tag + "_b")
    for ($i = 1; $i -le $max; $i++) {
        (& $a -s $d shell input swipe $x $y $x $y $dur) | Out-Null
        Start-Sleep -Seconds 4
        $after = ShotSize ($tag + "_a")
        if ($after -ne $before -and $after -gt 0) { L "press_ok $tag try=$i"; return $true }
    }
    L "press_stuck $tag"
    return $false
}

L "=== start sess=$Sess port=$ProxyPort adb=$Adb ==="
if ($Rotate) {
    for ($rk = 0; $rk -lt 8; $rk++) {
        Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match ('relay_aw\.py.*--port\s+' + $ProxyPort + '(\s|$)') } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        Start-Sleep -Seconds 2
        $listen = (Get-NetTCPConnection -LocalPort $ProxyPort -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count
        if (-not $listen) { break }
    }
}
$listen = (Get-NetTCPConnection -LocalPort $ProxyPort -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count
if ((-not $listen) -or $Rotate) {
    $tag = '' + $Sess + (Get-Random -Minimum 100000 -Maximum 999999)
    $ar = @('C:\px-signup\relay_aw.py', '--port', "$ProxyPort", '--line', '1', '--session', $tag)
    if ($Up -ne '') { $ar += @('--up', $Up) }
    Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList $ar -RedirectStandardOutput "C:\px-signup\relay_$ProxyPort.out" -RedirectStandardError "C:\px-signup\relay_${ProxyPort}_err.out" -PassThru -WindowStyle Hidden | Out-Null
    Start-Sleep -Seconds 5
}
$ip = ''
for ($i = 0; $i -lt 3 -and -not $ip; $i++) {
    $ip = (& curl.exe -s --max-time 15 -x http://127.0.0.1:$ProxyPort https://api.ipify.org 2>$null) -join ''
    if (-not $ip) { Start-Sleep -Seconds 3 }
}
L "exit=$ip"
if (-not $ip) { L "RELAY_DEAD"; exit 2 }

(& $a connect $d) | Out-Null
$c = (& $a -s $d shell pm clear com.roblox.client) -join ''
L "pm_clear=$c"
(& $a -s $d shell settings put global http_proxy ('172.168.1.228:' + $ProxyPort)) | Out-Null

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
if (-not (PressUntil 640 426 200 "create" 6)) { L "STUCK_CREATE"; exit 4 }
Start-Sleep -Seconds 6
L "terms continue"
if (-not (PressUntil 640 400 900 "terms" 5)) { L "STUCK_TERMS"; exit 4 }
Start-Sleep -Seconds 3
L "wheel"
for ($m = 1; $m -le 2; $m++) { (& $a -s $d shell input swipe 370 340 370 200 400) | Out-Null; Start-Sleep -Milliseconds 1200 }
(& $a -s $d shell input swipe 950 300 950 240 700) | Out-Null; Start-Sleep -Milliseconds 400
for ($i = 1; $i -le 12; $i++) { (& $a -s $d shell input swipe 950 400 950 620 700) | Out-Null; Start-Sleep -Milliseconds 350 }
Start-Sleep -Seconds 2
if (-not (PressUntil 640 510 900 "confirm" 5)) { L "STUCK_PICKER"; exit 4 }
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
PressUntil 640 400 900 "cont" 5 | Out-Null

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

(& $a -s $d shell am force-stop com.roblox.client) | Out-Null
Start-Sleep -Seconds 2
$h = ''
for ($hi = 1; $hi -le 4; $hi++) {
    Remove-Item 'C:\px-signup\awdata' -Recurse -Force -ErrorAction SilentlyContinue
    (& $a -s $d pull /data/data/com.roblox.client/app_webview 'C:\px-signup\awdata' 2>&1) | Out-Null
    $h = (& 'C:\Program Files\Python313\python.exe' 'C:\px-signup\ld_harvest.py' $U 2>&1) -join ' '
    if ($h -match 'cookie_ok') { break }
    Start-Sleep -Seconds 10
}
L "harvest=$h tries=$hi"

$v = (& curl.exe -s --max-time 20 ("https://users.roblox.com/v1/users/search?keyword=" + $U + "&limit=10") 2>$null) -join ''
if ($v -match ('"name":"' + $U + '"')) { L "VERIFIED_IN_API" } else { L "API_MISS: " + $v.Substring(0, [Math]::Min(120, $v.Length)) }
Add-Content 'C:\px-signup\ld_accounts.txt' ($U + ':' + $P)
L "=== done ==="
