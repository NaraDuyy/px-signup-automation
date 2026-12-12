param([string]$U = 'ldzhold7701')
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$log = 'C:\px-signup\px12.txt'
function L($m) { Add-Content $log ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
function Shot($n) {
    (& $a -s $d shell screencap -p /sdcard/hx.png) | Out-Null
    (& $a -s $d pull /sdcard/hx.png ("C:\px-signup\shots\px_$n.png")) | Out-Null
    (Get-Item ("C:\px-signup\shots\px_$n.png")).Length
}
$port = $null
foreach ($p in 18081..18100) {
    $c = Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue
    if ($c) { $port = $p; break }
}
L ("relay_port=" + $port)
if (-not $port) { L "NO_RELAY"; exit 9 }
(& $a connect $d) | Out-Null
(& $a -s $d shell pm clear com.roblox.client) | Out-Null
(& $a -s $d shell settings put global http_proxy ("172.168.1.228:" + $port)) | Out-Null
(& $a -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash) | Out-Null
Start-Sleep -Seconds 26
L ("landing=" + (Shot 'a_land'))
(& $a -s $d shell input tap 360 934) | Out-Null
Start-Sleep -Seconds 6
for ($i = 0; $i -lt 16; $i++) { (& $a -s $d shell input swipe 561 950 561 730 100) | Out-Null; Start-Sleep -Milliseconds 850 }
Start-Sleep -Seconds 2
(& $a -s $d shell input tap 192 940) | Out-Null
Start-Sleep -Milliseconds 1600
(& $a -s $d shell input tap 392 940) | Out-Null
Start-Sleep -Milliseconds 1600
(& $a -s $d shell input tap 360 1073) | Out-Null
Start-Sleep -Seconds 4
(& $a -s $d shell input tap 360 523) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $U) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
L ("form=" + (Shot 'b_form'))
(& $a -s $d shell input tap 360 877) | Out-Null
Start-Sleep -Seconds 16
$sz = Shot 'c_after'
L ("after_continue=" + $sz)
'relay=' + $port + ' form=' + (Get-Item 'C:\px-signup\shots\px_b_form.png').Length + ' after=' + $sz
