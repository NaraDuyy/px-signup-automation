$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adb = 'C:\px-signup\platform-tools\adb.exe'
$out = 'C:\px-signup\boot20.txt'
'start ' + (Get-Date -Format 'HH:mm:ss') | Out-File $out -Encoding ascii
foreach ($i in 10..19) {
  $r = & $lc launch --index $i 2>&1
  ('launch ' + $i + ' -> ' + ($r -join ' ')) | Out-File $out -Append -Encoding ascii
  Start-Sleep -Seconds 2
}
Start-Sleep -Seconds 60
foreach ($i in 10..19) {
  $p = [string](5555 + 2 * $i)
  (& $adb -P 5038 connect ('127.0.0.1:' + $p) 2>&1) | Out-File $out -Append -Encoding ascii
}
Start-Sleep -Seconds 3
(& $adb -P 5038 devices) | Out-File $out -Append -Encoding ascii
'done ' + (Get-Date -Format 'HH:mm:ss') | Out-File $out -Append -Encoding ascii
