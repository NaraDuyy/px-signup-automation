$ErrorActionPreference = 'SilentlyContinue'
"--- splice ---"
& cmd.exe /c 'copy /b C:\px-signup\roblox.apk+C:\px-signup\apk_tail.bin C:\px-signup\roblox_full.apk' | Out-Null
$full = Get-Item 'C:\px-signup\roblox_full.apk'
"full_bytes=" + $full.Length
$md5 = (Get-FileHash 'C:\px-signup\roblox_full.apk' -Algorithm MD5).Hash.ToLower()
"md5=$md5"
"md5_match=" + ($md5 -eq 'cf9ca8d29bf6ea9ec930cb494833a8ea')
if ($md5 -ne 'cf9ca8d29bf6ea9ec930cb494833a8ea') { "ABORT: hash mismatch"; exit 1 }
"--- install ---"
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a connect $d | Out-Null
$r = & $a -s $d install -r 'C:\px-signup\roblox_full.apk' 2>&1
"install_out=" + ($r -join ' | ')
"--- verify ---"
(& $a -s $d shell pm path com.roblox.client) | ForEach-Object { "  " + $_ }
