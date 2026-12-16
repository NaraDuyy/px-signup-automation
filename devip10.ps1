$adb = 'C:\px-signup\platform-tools\adb.exe'
$ports = @('5555','5557','5559','5561','5563','5565','5567','5569','5571','5573')
$out = 'C:\px-signup\devip10.txt'
('ip ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
foreach ($p in $ports) {
  $s = '127.0.0.1:' + $p
  $ip = & $adb -P 5038 -s $s shell 'curl -s --max-time 10 https://api.ipify.org' 2>&1
  ($p + ' ' + (($ip -join '')).Trim()) | Out-File $out -Append -Encoding ascii
}
'done' | Out-File $out -Append -Encoding ascii
