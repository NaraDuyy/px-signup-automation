param([string]$U = 'ldzform4411', [int]$ProxyPort = 18111, [string]$Sess = 'fm1')
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5579'
$L = { param($m) Add-Content 'C:\px-signup\pt_form.txt' ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
if (Test-Path 'C:\px-signup\pt_form.txt') { Remove-Item 'C:\px-signup\pt_form.txt' -Force }
Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match ('relay_aw\.py.*--port\s+' + $ProxyPort + '(\s|$)') } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
$ar = @('C:\px-signup\relay_aw.py', '--port', "$ProxyPort", '--line', '1', '--session', $Sess)
Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList $ar -RedirectStandardOutput "C:\px-signup\relay_$ProxyPort.out" -RedirectStandardError "C:\px-signup\relay_${ProxyPort}_err.out" -WindowStyle Hidden | Out-Null
Start-Sleep -Seconds 6
$ip = (& curl.exe -s --max-time 15 -x http://127.0.0.1:$ProxyPort https://api.ipify.org 2>$null) -join ''
& $L "exit=$ip"
(& $a connect $d) | Out-Null
(& $a -s $d shell pm clear com.roblox.client) | Out-Null
(& $a -s $d shell settings put global http_proxy ('172.168.1.228:' + $ProxyPort)) | Out-Null
(& $a -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash) | Out-Null
Start-Sleep -Seconds 32
(& $a -s $d shell input tap 360 1024) | Out-Null
Start-Sleep -Seconds 8
for ($i = 0; $i -lt 15; $i++) { (& $a -s $d shell input swipe 563 1000 563 780 100) | Out-Null; Start-Sleep -Milliseconds 1100 }
(& $a -s $d shell input tap 185 984) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input tap 396 984) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input tap 360 1136) | Out-Null
Start-Sleep -Seconds 5
(& $a -s $d shell input tap 360 393) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $U) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/f0.png) | Out-Null
(& $a -s $d pull /sdcard/f0.png ("C:\px-signup\shots\" + $U + "_kbd.png")) | Out-Null
(& $L 'shot_kbd')
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 3
(& $a -s $d shell screencap -p /sdcard/f1.png) | Out-Null
(& $a -s $d pull /sdcard/f1.png ("C:\px-signup\shots\" + $U + "_nokbd.png")) | Out-Null
(& $L 'shot_nokbd')
