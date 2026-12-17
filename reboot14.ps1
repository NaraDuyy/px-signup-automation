$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$out = 'C:\px-signup\reboot14.txt'
('reboot14 ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
(& $lc reboot --index 14 2>&1) | Out-File $out -Append -Encoding ascii
'wait' | Out-File $out -Append -Encoding ascii
Start-Sleep -Seconds 75
$adb = 'C:\px-signup\platform-tools\adb.exe'
(& $adb -P 5038 connect 127.0.0.1:5583 2>&1) | Out-File $out -Append -Encoding ascii
Start-Sleep -Seconds 5
$b = (& $adb -P 5038 -s 127.0.0.1:5583 shell getprop sys.boot_completed 2>&1) -join ''
('boot=' + $b) | Out-File $out -Append -Encoding ascii
'done ' + (Get-Date -Format 'HH:mm:ss') | Out-File $out -Append -Encoding ascii
