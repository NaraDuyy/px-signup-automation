$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5615'
$port = 18085
$listen = (Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count
if (-not $listen) {
    Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList @('C:\px-signup\relay_aw.py', '--port', "$port", '--line', '1', '--session', ('p36' + (Get-Random -Minimum 100000 -Maximum 999999))) -RedirectStandardOutput "C:\px-signup\relay_$port.out" -RedirectStandardError "C:\px-signup\relay_${port}_err.out" -WindowStyle Hidden | Out-Null
    Start-Sleep -Seconds 6
}
'ip=' + ((& curl.exe -s --max-time 15 -x "http://127.0.0.1:$port" https://api.ipify.org 2>$null) -join '')
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell settings put global http_proxy ("172.168.1.228:" + $port) 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell input tap 360 488 2>&1 | Out-Null
Start-Sleep -Seconds 12
& $adm -s $d shell screencap -p /sdcard/q1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/q1.png 'C:\px-signup\shots\pq1.png' 2>&1 | Out-Null
'b=' + (Get-Item 'C:\px-signup\shots\pq1.png').Length
