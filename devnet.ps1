$adb = 'C:\px-signup\platform-tools\adb.exe'
foreach ($p in @('5555','5557','5561')) {
  $s = '127.0.0.1:' + $p
  $ip = & $adb -P 5038 -s $s shell 'curl -s --max-time 15 https://api.ipify.org' 2>&1
  $t = & $adb -P 5038 -s $s shell 'curl -s -o /dev/null -w "%{time_total}" --max-time 15 https://www.roblox.com' 2>&1
  "$p ip=$ip t=$t"
}
