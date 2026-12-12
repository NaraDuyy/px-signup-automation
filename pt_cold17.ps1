$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
(& $lc quit --index 17) | Out-Null
Start-Sleep -Seconds 6
Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
$r = ((& $lc modify --index 17 --root 1 2>&1) -join ' ')
'root_rc=' + $r
$p = 'C:\LDPlayer\LDPlayer9\vms\config\leidian17.config'
'cfg_root=' + (((Get-Content $p -Raw) -split "`n" | Where-Object { $_ -match 'rootPermission' }) -join ' | ')
Set-Content 'C:\px-signup\instances.txt' '17' -Encoding ASCII
(& schtasks /end /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 2
(& schtasks /run /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 110
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
(& $a connect 127.0.0.1:5589) | Out-Null
Start-Sleep -Seconds 3
'id=' + ((& $a -s 127.0.0.1:5589 shell id) -join ' ')
