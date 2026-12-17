$adb = 'C:\px-signup\platform-tools\adb.exe'
$ports = @()
foreach ($i in 0..19) { $ports += [string](5555 + 2 * $i) }
$out = 'C:\px-signup\devip20.txt'
('ip ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
foreach ($p in $ports) {
  $s = '127.0.0.1:' + $p
  $ip = & $adb -P 5038 -s $s shell 'curl -s --max-time 10 https://api.ipify.org' 2>&1
  ($p + ' ' + (($ip -join '')).Trim()) | Out-File $out -Append -Encoding ascii
}
'done' | Out-File $out -Append -Encoding ascii
