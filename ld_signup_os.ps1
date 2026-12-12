param(
  [string]$U, [string]$P, [int]$Idx,
  [string]$Adb = 'C:\LDPlayer\LDPlayer9\adb.exe',
  [int]$ProxyPort, [int]$Year = 2005
)
$d = '127.0.0.1:' + (5555 + 2 * $Idx)
$q = 'C:\px-signup\q'
function L($m) { Add-Content ("C:\px-signup\pt20_$Idx.out") ('  ' + (Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
function Shot($n) {
  (& $Adb -s $d shell screencap -p /sdcard/os.png) | Out-Null
  $f = "C:\px-signup\shots\os${Idx}_$n.png"
  (& $Adb -s $d pull /sdcard/os.png $f) | Out-Null
  if (Test-Path $f) { (Get-Item $f).Length } else { 0 }
}
function OsCmd($json) {
  $name = '{0}_{1}.json' -f $Idx, [DateTime]::UtcNow.Ticks
  $cf = Join-Path $q $name
  Set-Content $cf $json -Encoding ASCII
  $rf = Join-Path $q ($name -replace '\.json$', '.res.json')
  for ($i = 0; $i -lt 120; $i++) {
    if (Test-Path $rf) { $r = Get-Content $rf -Raw; Remove-Item $rf -Force; return $r }
    Start-Sleep -Milliseconds 200
  }
  return '{"error":"timeout"}'
}
function OsClick($x, $y) { OsCmd ('{"op":"click","idx":' + $Idx + ',"gx":' + $x + ',"gy":' + $y + '}') | Out-Null; Start-Sleep -Milliseconds 500 }
function OsHold($x, $y, $ms) { OsCmd ('{"op":"hold","idx":' + $Idx + ',"gx":' + $x + ',"gy":' + $y + ',"ms":' + $ms + '}') | Out-Null }

L "=== start OS idx=$Idx port=$ProxyPort ==="
(& $Adb connect $d) | Out-Null
Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like "*--port $ProxyPort *" } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
$sess = 'os' + $Idx + ([int](Get-Random -Maximum 9999))
Start-Process 'C:\Program Files\Python313\python.exe' -ArgumentList @("C:\px-signup\relay_aw.py","--port","$ProxyPort","--line","1","--session","$sess") -WindowStyle Hidden
Start-Sleep -Seconds 4
(& $Adb -s $d shell pm clear com.roblox.client) | Out-Null
(& $Adb -s $d shell settings put global http_proxy ("172.168.1.228:" + $ProxyPort)) | Out-Null
(& $Adb -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash) | Out-Null
Start-Sleep -Seconds 28
L ("landing=" + (Shot 'a'))
OsClick 360 934
Start-Sleep -Seconds 7
L ("create=" + (Shot 'b'))
for ($i = 0; $i -lt 16; $i++) { (& $Adb -s $d shell input swipe 561 950 561 730 100) | Out-Null; Start-Sleep -Milliseconds 850 }
Start-Sleep -Seconds 2
(& $Adb -s $d shell input tap 192 940) | Out-Null
Start-Sleep -Milliseconds 1600
(& $Adb -s $d shell input tap 392 940) | Out-Null
Start-Sleep -Milliseconds 1600
(& $Adb -s $d shell input tap 360 1073) | Out-Null
Start-Sleep -Seconds 4
(& $Adb -s $d shell input tap 360 523) | Out-Null
Start-Sleep -Seconds 2
(& $Adb -s $d shell input text $U) | Out-Null
Start-Sleep -Seconds 2
(& $Adb -s $d shell input keyevent 4) | Out-Null
Start-Sleep -Seconds 2
L ("form=" + (Shot 'c'))
OsClick 360 877
Start-Sleep -Seconds 16
$sz = Shot 'd'
L "after_continue=$sz"
if ($sz -lt 50000) {
  L "PX_HOLD"
  OsHold 360 302 6000
  Start-Sleep -Seconds 8
  $sz = Shot 'e'
  L "after_hold=$sz"
}
if ($sz -lt 50000) { L "PX_BLOCKED"; exit 6 }
(& $Adb -s $d shell input tap 360 484) | Out-Null
Start-Sleep -Seconds 1
(& $Adb -s $d shell input text $P) | Out-Null
Start-Sleep -Seconds 2
OsClick 360 200
Start-Sleep -Seconds 2
OsClick 360 628
Start-Sleep -Seconds 18
$sz2 = Shot 'f'
$ok = [bool]((& $Adb -s $d logcat -d -t 900 | Select-String 'INIT_STATE_DONE_OK' | Select-Object -Last 1))
L ("pw_done=$sz2 signup_ok=$ok")
(& $Adb -s $d shell am force-stop com.roblox.client) | Out-Null
Start-Sleep -Seconds 3
Remove-Item ("C:\px-signup\aw_$Idx") -Recurse -Force -ErrorAction SilentlyContinue
(& $Adb -s $d pull /data/data/com.roblox.client/app_webview ("C:\px-signup\aw_$Idx") 2>&1) | Out-Null
$h = (& 'C:\Program Files\Python313\python.exe' 'C:\px-signup\ld_harvest.py' $U 2>&1) -join ' '
L ("harvest=" + $h)
L ("DONE ok=$ok")
