$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adb = 'C:\px-signup\platform-tools\adb.exe'
$out = 'C:\px-signup\bootnew2.txt'
'start ' + (Get-Date -Format 'HH:mm:ss') | Out-File $out -Encoding ascii
foreach ($i in @(4,5,6,7,8,9,2)) {
  $r = & $lc launch --index $i 2>&1
  ('launch ' + $i + ' -> ' + ($r -join ' ')) | Out-File $out -Append -Encoding ascii
  Start-Sleep -Seconds 2
}
Start-Sleep -Seconds 55
foreach ($p in @('5559','5563','5565','5567','5569','5571','5573')) {
  (& $adb -P 5038 connect ('127.0.0.1:' + $p) 2>&1) | Out-File $out -Append -Encoding ascii
}
Start-Sleep -Seconds 3
(& $adb -P 5038 devices) | Out-File $out -Append -Encoding ascii
'done ' + (Get-Date -Format 'HH:mm:ss') | Out-File $out -Append -Encoding ascii
