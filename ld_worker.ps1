param([int]$Idx, [int]$Adb, [int]$ProxyPort, [int]$MaxAccts = 0, [int]$Line = 1, [switch]$NoProxy)
$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = "127.0.0.1:$Adb"
$tag = "rb$Idx"
$log = 'C:\px-signup\fleet.log'
function L($m) { $t = (Get-Date).ToString('HH:mm:ss'); Add-Content $log ("$t $tag " + $m) }

L "worker start adb=$Adb proxy=$ProxyPort line=$Line"
(& $a connect $d) | Out-Null
(& $a -s $d root) | Out-Null
Start-Sleep -Seconds 4
(& $a connect $d) | Out-Null
Start-Sleep -Seconds 2
$booted = $false
for ($i = 0; $i -lt 40; $i++) {
    $bc = (& $a -s $d shell getprop sys.boot_completed) -join ''
    if ($bc -match '1') { $booted = $true; break }
    Start-Sleep -Seconds 5
}
L "booted=$booted"
if (-not $booted) { L "ABORT no boot"; exit 9 }
(& $a -s $d shell wm size reset) | Out-Null
(& $a -s $d shell wm density reset) | Out-Null
(& $a -s $d shell pm disable-user --user 0 com.heo.heoswap) | Out-Null
(& $a -s $d shell pm disable-user --user 0 com.android.coreservice) | Out-Null
(& $a -s $d shell pm disable-user --user 0 amirz.rootless.nexuslauncher) | Out-Null

$n = 0
while ($true) {
    if ($MaxAccts -gt 0 -and $n -ge $MaxAccts) { L "worker done n=$n"; break }
    $n++
    $sess = -join ((97..122) + (48..57) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
    if ($NoProxy) {
        (& $a -s $d shell settings put global http_proxy :0) | Out-Null
        $ip = 'direct'
    } else {
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match ("--port " + $ProxyPort + " ") } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 1
    $cmd = 'cmd.exe /c ""C:\Program Files\Python313\python.exe" "C:\px-signup\relay_multi.py" --port ' + $ProxyPort + ' --line ' + $Line + ' --session ' + $sess + ' >> C:\px-signup\relay_out_' + $ProxyPort + '.log 2>&1"'
    Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\px-signup' } | Out-Null
    Start-Sleep -Seconds 3
    $ip = ''
    for ($k = 0; $k -lt 3 -and -not $ip; $k++) {
        $ip = (& curl.exe -s --max-time 12 -x ("http://127.0.0.1:" + $ProxyPort) https://api.ipify.org 2>$null) -join ''
        if (-not $ip) { Start-Sleep -Seconds 2 }
    }
    if (-not $ip) { L "relay_dead attempt=$n"; continue }
    (& $a -s $d shell settings put global http_proxy ("172.168.1.228:" + $ProxyPort)) | Out-Null
    }

    $pre = -join ((97..122) | Get-Random -Count 2 | ForEach-Object { [char]$_ })
    $dig = -join ((48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })
    $u = $pre + $dig
    $pw = (-join (((97..122) + (65..90) + (48..57)) | Get-Random -Count 12 | ForEach-Object { [char]$_ })) + "!a"
    L "attempt=$n user=$u exit=$ip"

    (& $a -s $d shell pm clear com.roblox.client) | Out-Null
    (& $a -s $d logcat -c) | Out-Null
    (& $a -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1) | Out-Null
    $ready = $false
    for ($i = 0; $i -lt 26; $i++) {
        Start-Sleep -Seconds 5
        $r = (& $a -s $d logcat -d -t 200 | Select-String 'onAppReady' | Select-Object -Last 1)
        if ($r) { $ready = $true; break }
    }
    if (-not $ready) { L "no_landing user=$u"; continue }
    Start-Sleep -Seconds 6
    (& $a -s $d shell input tap 640 426) | Out-Null
    Start-Sleep -Seconds 6
    for ($i = 1; $i -le 10; $i++) { (& $a -s $d shell input swipe 960 150 960 550 400) | Out-Null; Start-Sleep -Milliseconds 650 }
    Start-Sleep -Seconds 2
    (& $a -s $d shell input tap 640 509) | Out-Null
    Start-Sleep -Seconds 5
    (& $a -s $d shell input tap 640 524) | Out-Null
    Start-Sleep -Seconds 2
    (& $a -s $d shell input text $u) | Out-Null
    Start-Sleep -Seconds 1
    (& $a -s $d shell input keyevent 4) | Out-Null
    Start-Sleep -Seconds 2
    (& $a -s $d shell input swipe 640 620 640 260 450) | Out-Null
    Start-Sleep -Seconds 2
    (& $a -s $d shell input tap 640 401) | Out-Null

    $ok = $false
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Seconds 4
        $r = (& $a -s $d logcat -d -t 300 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1)
        if ($r) { $ok = $true; break }
    }
    if (-not $ok) {
        (& $a -s $d shell screencap -p ("/sdcard/f_" + $u + ".png")) | Out-Null
        (& $a -s $d pull ("/sdcard/f_" + $u + ".png") ("C:\px-signup\shots\") 2>&1) | Out-Null
        L "signup_fail user=$u"
        continue
    }
    Start-Sleep -Seconds 4
    (& $a -s $d shell input tap 640 371) | Out-Null
    Start-Sleep -Seconds 2
    (& $a -s $d shell input text $pw) | Out-Null
    Start-Sleep -Seconds 1
    (& $a -s $d shell input keyevent 4) | Out-Null
    Start-Sleep -Seconds 3
    (& $a -s $d shell input tap 640 584) | Out-Null
    Start-Sleep -Seconds 10

    $dir = "C:\px-signup\awdata_$Adb"
    Remove-Item $dir -Recurse -Force
    (& $a -s $d pull /data/data/com.roblox.client/app_webview $dir 2>&1) | Out-Null
    $h = (& 'C:\Program Files\Python313\python.exe' 'C:\px-signup\ld_harvest.py' $u ($dir + '\Default\Cookies') 2>&1) -join ' '
    Add-Content 'C:\px-signup\ld_accounts.txt' ($u + ':' + $pw)
    L "created user=$u harvest=$h"
}
