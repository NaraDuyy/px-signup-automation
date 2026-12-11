$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$cred = (Get-Content 'C:\px-signup\aw_creds.txt' -Raw).Trim()
$p = $cred.Split(':')[1]
"pass_len=" + $p.Length
"--- rotate relay session ---"
Set-Content -Path 'C:\px-signup\relay_select.txt' -Value '2' -Encoding ASCII
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'relay_aw' } | ForEach-Object { "  kill relay pid=" + $_.ProcessId; Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 2
Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\relay_aw.py' -WindowStyle Hidden -RedirectStandardOutput 'C:\px-signup\relay.out' -RedirectStandardError 'C:\px-signup\relay.err'
Start-Sleep -Seconds 4
"relay_check=" + ((& curl.exe -s --max-time 20 -x http://127.0.0.1:18080 https://api.ipify.org 2>$null) -join '')
"--- fill password ---"
(& $a -s $d shell input tap 640 600) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input text $p) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell input swipe 640 620 640 300 400) | Out-Null
Start-Sleep -Seconds 2
(& $a -s $d shell screencap -p /sdcard/n1.png) | Out-Null
(& $a -s $d pull /sdcard/n1.png 'C:\px-signup\n1.png') | Out-Null
"shot=" + (Get-Item 'C:\px-signup\n1.png').Length
