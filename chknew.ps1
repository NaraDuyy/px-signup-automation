$adb = 'C:\px-signup\platform-tools\adb.exe'
$out = 'C:\px-signup\chknew.txt'
('chk ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
foreach ($i in 10..19) {
  $s = '127.0.0.1:' + (5555 + 2 * $i)
  $b = (& $adb -P 5038 -s $s shell getprop sys.boot_completed) -join ''
  $pk = (& $adb -P 5038 -s $s shell pm list packages 2>&1) | Select-String 'blinkt'
  $rb = (& $adb -P 5038 -s $s shell pm list packages 2>&1) | Select-String 'roblox'
  $ver = (& $adb -P 5038 -s $s shell dumpsys package com.roblox.client 2>&1) | Select-String 'versionName' | Select-Object -First 1
  $px = (& $adb -P 5038 -s $s shell settings get global http_proxy) -join ''
  ($s + ' boot=' + $b.Trim() + ' ovpn=' + ($pk -join ',').Trim() + ' rbx=' + ($rb -join ',').Trim() + ' ver=' + ($ver -join '').Trim() + ' px=' + $px.Trim()) | Out-File $out -Append -Encoding ascii
}
'done' | Out-File $out -Append -Encoding ascii
