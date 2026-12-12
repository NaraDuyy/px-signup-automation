param([string]$U, [string]$P, [string]$Sess = '1', [string]$Adb = '127.0.0.1:5619', [int]$ProxyPort = 18081, [switch]$Rotate, [string]$Up = '', [int]$Year = 2005, [switch]$MapOnly)
$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = $Adb
$log = 'C:\px-signup\ld_signup.log'
New-Item -ItemType Directory -Force -Path 'C:\px-signup\shots' | Out-Null
function L($m) { $t = (Get-Date).ToString('HH:mm:ss'); Add-Content $log ("$t $U [PT] $m"); Write-Output "  $t $m" }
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

L "=== start PT sess=$Sess port=$ProxyPort adb=$Adb ==="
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

(& $a -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash) | Out-Null
$ready = $false
for ($i = 0; $i -lt 26; $i++) {
    Start-Sleep -Seconds 5
    $r = (& $a -s $d logcat -d -t 150 | Select-String 'onAppReady' | Select-Object -Last 1)
    if ($r) { $ready = $true; break }
    $f = (& $a -s $d shell "dumpsys window | grep -m1 mCurrentFocus") -join ' '
    if ($f -notmatch 'roblox') { (& $a -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash) | Out-Null }
}
L "landing_ready=$ready"
Start-Sleep -Seconds 6

# orientation guard: portrait only (evaluate while Roblox is foregrounded)
$o = (& $a -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
$m = [regex]::Match([string]$o, 'app (\d+) x (\d+).*rotation (\d+)')
$aw = [int]$m.Groups[1].Value; $ah = [int]$m.Groups[2].Value
L "appspace=${aw}x${ah}"
if ($aw -gt $ah) { L "LANDSCAPE_ADB_USE_OTHER_DRIVER"; exit 5 }

L "tap create"
if (-not (PressUntil 360 934 200 "create" 6)) { L "STUCK_CREATE"; exit 4 }
Start-Sleep -Seconds 6

# birthday modal: 220px fling at 100ms moves the year wheel exactly one year
$drops = [Math]::Max(0, 2020 - $Year)
L "year_flings=$drops"
for ($i = 1; $i -le $drops; $i++) {
    (& $a -s $d shell input swipe 563 1000 563 780 100) | Out-Null
    Start-Sleep -Milliseconds 1100
}
Start-Sleep -Seconds 2
# flinging unselects month/day -> re-pick January and day 1 from the visible rows
(& $a -s $d shell input tap 192 940) | Out-Null
Start-Sleep -Milliseconds 1200
(& $a -s $d shell input tap 392 940) | Out-Null
Start-Sleep -Milliseconds 1500
L "confirm birthday"
if (-not (PressUntil 360 1073 200 "dobok" 4)) { L "STUCK_PICKER"; exit 4 }
Start-Sleep -Seconds 3

L "username $U"
(& $a -s $d shell input tap 360 523) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $U) | Out-Null
Start-Sleep -Seconds 1
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/st1.png) | Out-Null
(& $a -s $d pull /sdcard/st1.png ("C:\px-signup\shots\" + $U + "_1.png")) | Out-Null

L "continue step1"
(& $a -s $d shell input tap 360 877) | Out-Null
$px = $false
for ($ci = 1; $ci -le 4; $ci++) {
    Start-Sleep -Seconds 14
    $sz = ShotSize ("c" + $ci)
    L "after_continue=$sz try=$ci"
    if ($sz -ge 45000) { break }
    if ($ci -eq 1) { $px = $true }
    (& $a -s $d shell input tap 51 91) | Out-Null
    Start-Sleep -Seconds 4
    (& $a -s $d shell input tap 360 877) | Out-Null
}
if ($px) { L "PX_CHALLENGE_SEEN" }
if ($sz -lt 45000) { L "PX_HOLD_BLOCKED"; exit 6 }

# post-submit: if a password step is shown, set the password and finish
L "password step"
(& $a -s $d shell input tap 360 470) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $P) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input tap 360 603) | Out-Null
$pwshot = ShotSize "pw1"
L "pw_after=$pwshot"

if ($MapOnly) {
    for ($mi = 1; $mi -le 6; $mi++) {
        $ms = ShotSize ("map" + $mi)
        L "map$mi=$ms"
        Start-Sleep -Seconds 8
    }
    L "MAP_STOP"
    (& $a -s $d shell settings delete global http_proxy) | Out-Null
    exit 0
}


$ok = $false
for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Seconds 4
    $r = (& $a -s $d logcat -d -t 300 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1)
    if ($r) { $ok = $true; break }
}
L "signup_ok=$ok"
if (-not $ok) {
    (& $a -s $d shell screencap -p /sdcard/st2.png) | Out-Null
    (& $a -s $d pull /sdcard/st2.png ("C:\px-signup\shots\" + $U + "_FAIL.png")) | Out-Null
    L "attempt_failed"
    exit 3
}

Start-Sleep -Seconds 8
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
(& $a -s $d shell settings delete global http_proxy) | Out-Null
L "=== done ==="
