$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
$port = 18081
$U = 'ptldz' + (Get-Random -Minimum 100000 -Maximum 999999)
Set-Content 'C:\px-signup\pt_last.txt' -Value ($U + ' PENDING') -Encoding ASCII
$listen = (Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count
if (-not $listen) {
    Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList @('C:\px-signup\relay_aw.py', '--port', "$port", '--line', '1', '--session', ('p32' + (Get-Random -Minimum 100000 -Maximum 999999))) -RedirectStandardOutput "C:\px-signup\relay_$port.out" -RedirectStandardError "C:\px-signup\relay_${port}_err.out" -WindowStyle Hidden | Out-Null
    Start-Sleep -Seconds 5
}
$ip = (& curl.exe -s --max-time 15 -x http://127.0.0.1:$port https://api.ipify.org 2>$null) -join ''
"exit=$ip"
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell settings put global http_proxy ("172.168.1.228:" + $port) 2>&1 | Out-Null
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
& $adm -s $d shell pm clear com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 45
& $adm -s $d shell input tap 360 1024 2>&1 | Out-Null
Start-Sleep -Seconds 6
for ($i = 1; $i -le 15; $i++) {
    & $adm -s $d shell input swipe 563 1000 563 780 100 2>&1 | Out-Null
    Start-Sleep -Milliseconds 1100
}
Start-Sleep -Seconds 2
& $adm -s $d shell input tap 185 984 2>&1 | Out-Null
Start-Sleep -Milliseconds 1200
& $adm -s $d shell input tap 396 984 2>&1 | Out-Null
Start-Sleep -Milliseconds 1500
& $adm -s $d shell input tap 360 1136 2>&1 | Out-Null
Start-Sleep -Seconds 5
& $adm -s $d shell input tap 360 393 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell input text $U 2>&1 | Out-Null
Start-Sleep -Seconds 1
& $adm -s $d shell input keyevent 4 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell input tap 360 657 2>&1 | Out-Null
Start-Sleep -Seconds 25
& $adm -s $d shell screencap -p /sdcard/k1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/k1.png 'C:\px-signup\shots\pk1.png' 2>&1 | Out-Null
"user=$U"
