$adb = 'C:\px-signup\platform-tools\adb.exe'
$s = '127.0.0.1:5559'
$out = 'C:\px-signup\prep5559.txt'
('prep ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
(& $adb -P 5038 -s $s shell settings put global http_proxy :0 2>&1) | Out-File $out -Append -Encoding ascii
(& $adb -P 5038 -s $s install -r C:\px-signup\vpn\openvpn.apk 2>&1) | Out-File $out -Append -Encoding ascii
(& $adb -P 5038 -s $s shell pm list packages openvpn 2>&1) | Out-File $out -Append -Encoding ascii
(& $adb -P 5038 -s $s shell settings get global http_proxy 2>&1) | Out-File $out -Append -Encoding ascii
'done' | Out-File $out -Append -Encoding ascii
