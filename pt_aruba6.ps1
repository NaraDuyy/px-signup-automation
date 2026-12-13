$out = 'C:\px-signup\aruba6.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
foreach ($p in (Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue)) { if ($p.CommandLine -match 'leidian2') { A ('kill box ' + $p.ProcessId); Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue } }
Get-Process dnplayer -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 8
(& $lc modify --index 2 --resolution 1280,720,320) 2>&1 | Out-Null
$rl = (Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' | Select-String -Pattern '"width"|"height"|resolutionDpi' | ForEach-Object { $_.Line.Trim() }) -join ' '
A ('res=[' + $rl + ']')
(& schtasks /run /tn ld2boot) 2>&1 | Out-Null
Start-Sleep -Seconds 95
(& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null
(& $a connect $d) 2>&1 | Out-Null
Start-Sleep -Seconds 12
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim() -replace '\s+', ' '))
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '')))
(& $a -s $d shell screencap -p /sdcard/rc2.png) 2>&1 | Out-Null
(& $a -s $d pull /sdcard/rc2.png 'C:\px-signup\shots\rc2.png') 2>&1 | Out-Null
A ('dims=' + ((& 'C:\Program Files\Python313\python.exe' -c "import struct;d=open(r'C:\px-signup\shots\rc2.png','rb').read(33);print(struct.unpack('>II',d[16:24]))") -join ''))
(Get-Content $out -Raw)
