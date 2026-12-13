$out = 'C:\px-signup\geo14.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$py = 'C:\Program Files\Python313\python.exe'
$d = '127.0.0.1:5559'
function Dims($p) {
    $code = "import struct;d=open(r'$p','rb').read(33);print(struct.unpack('>II',d[16:24]))"
    return ((& $py -c $code) -join '')
}
(& $a -s $d shell am force-stop com.roblox.client) 2>&1 | Out-Null
(& $a -s $d shell wm size reset) 2>&1 | Out-Null
(& $a -s $d shell wm density reset) 2>&1 | Out-Null
(& $lc quit --index 2) 2>&1 | Out-Null
Start-Sleep -Seconds 8
foreach ($p in (Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue)) { if ($p.CommandLine -match 'leidian2') { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue; A ('killed box ' + $p.ProcessId) } }
Get-Process dnplayer -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 6
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
(& $lc modify --index 2 --resolution 720,1280,320 --cpu 2 --memory 2048) 2>&1 | Out-Null
$rl = (Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' | Select-String -Pattern '"width"|"height"|resolutionDpi' | ForEach-Object { $_.Line.Trim() }) -join ' '
A ('cfg=' + $rl)
(& schtasks /run /tn ld2boot) 2>&1 | Out-Null
Start-Sleep -Seconds 90
(& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null
(& $a connect $d) 2>&1 | Out-Null
Start-Sleep -Seconds 12
A ('devs=' + (((& $a devices) -join ' ').Trim() -replace '\s+', ' '))
A ('wm_boot=' + (((& $a -s $d shell wm size) -join '')))
(& $a -s $d shell screencap -p /sdcard/l.png) 2>&1 | Out-Null
(& $a -s $d pull /sdcard/l.png 'C:\px-signup\shots\l.png') 2>&1 | Out-Null
A ('dims_launcher=' + (Dims 'C:\px-signup\shots\l.png'))
(& $a -s $d shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash) 2>&1 | Out-Null
Start-Sleep -Seconds 30
(& $a -s $d shell screencap -p /sdcard/l2.png) 2>&1 | Out-Null
(& $a -s $d pull /sdcard/l2.png 'C:\px-signup\shots\l2.png') 2>&1 | Out-Null
A ('dims_app=' + (Dims 'C:\px-signup\shots\l2.png'))
(Get-Content $out -Raw)
