$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
$line = (& "$ld\ldconsole.exe" list2) | Where-Object { $_ -match ',rb1,' } | Select-Object -First 1
$port = ($line -split ',')[5]
"adb_port=$port"
& "$ld\adb.exe" connect ("127.0.0.1:" + $port)
& "$ld\adb.exe" devices
"--- props ---"
$d = "127.0.0.1:$port"
"release=" + ((& "$ld\adb.exe" -s $d shell getprop ro.build.version.release) -join '')
"sdk=" + ((& "$ld\adb.exe" -s $d shell getprop ro.build.version.sdk) -join '')
"abi=" + ((& "$ld\adb.exe" -s $d shell getprop ro.product.cpu.abi) -join '')
"abilist=" + ((& "$ld\adb.exe" -s $d shell getprop ro.product.cpu.abilist) -join '')
"model=" + ((& "$ld\adb.exe" -s $d shell getprop ro.product.model) -join '')
"--- download apk/xapk ---"
$out = 'C:\px-signup\roblox.xapk'
if (Test-Path $out) { Remove-Item $out -Force }
$code = & curl.exe -L -s -o $out -w "%{http_code}" --noproxy '*' --max-time 900 "https://d.apkpure.com/b/XAPK/com.roblox.client?version=latest"
"http=$code"
if (Test-Path $out) { "size_mb=" + [math]::Round((Get-Item $out).Length/1MB,1) }
