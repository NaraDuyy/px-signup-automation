$adb = 'C:\px-signup\platform-tools\adb.exe'
$out = 'C:\px-signup\diag20b.txt'
('diag ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
foreach ($i in 0..19) {
  $p = 5555 + 2 * $i
  $s = '127.0.0.1:' + $p
  $st = ((& $adb -P 5038 -s $s get-state 2>&1) -join ' ').Trim()
  $ip = ((& $adb -P 5038 -s $s shell curl -s --max-time 15 https://api.ipify.org 2>&1) -join '').Trim()
  ('' + $p + ' state=' + $st + ' ip=' + $ip) | Out-File $out -Append -Encoding ascii
}
$py = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin|rot_one' }
('py procs: ' + @($py).Count) | Out-File $out -Append -Encoding ascii
('done') | Out-File $out -Append -Encoding ascii
