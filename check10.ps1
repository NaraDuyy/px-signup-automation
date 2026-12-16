$adb = 'C:\px-signup\platform-tools\adb.exe'
$ports = @('5555','5557','5559','5561','5563','5565','5567','5569','5571','5573')
$out = 'C:\px-signup\check10.txt'
'chk ' + (Get-Date -Format 'HH:mm:ss') | Out-File $out -Encoding ascii
foreach ($p in $ports) {
  $s = '127.0.0.1:' + $p
  $bc = & $adb -P 5038 -s $s shell getprop sys.boot_completed 2>&1
  $pk = & $adb -P 5038 -s $s shell 'pm list packages roblox' 2>&1
  $ov = & $adb -P 5038 -s $s shell 'pm list packages openvpn' 2>&1
  $px = & $adb -P 5038 -s $s shell settings get global http_proxy 2>&1
  $ip = & $adb -P 5038 -s $s shell 'curl -s --max-time 8 https://api.ipify.org' 2>&1
  ($p + ' boot=' + (($bc -join '')).Trim() + ' rbx=' + (($pk -join ',') -replace 'package:', '') + ' ov=' + (($ov -join ',') -replace 'package:', '') + ' proxy=' + (($px -join '')).Trim() + ' ip=' + (($ip -join '')).Trim()) | Out-File $out -Append -Encoding ascii
}
'done' | Out-File $out -Append -Encoding ascii
