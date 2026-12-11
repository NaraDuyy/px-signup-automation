$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- wait for boot ---"
$port = $null
foreach ($i in 1..10) {
    $l = (& "$ld\ldconsole.exe" list2) | Where-Object { $_ -match ',rb1,' } | Select-Object -First 1
    $f = $l -split ','
    "  t+" + ($i*10) + "s state=" + $f[4] + " adb=" + $f[5]
    if ($f[4] -eq '1' -and $f[5] -ne '-1') { $port = $f[5]; break }
    Start-Sleep -Seconds 10
}
if (-not $port) {
    $l = (& "$ld\ldconsole.exe" list2) | Where-Object { $_ -match ',rb1,' } | Select-Object -First 1
    $port = ($l -split ',')[5]
}
"port=$port"
& "$ld\adb.exe" connect ("127.0.0.1:" + $port) | Out-Null
& "$ld\adb.exe" devices
$d = "127.0.0.1:$port"
"boot_completed=" + ((& "$ld\adb.exe" -s $d shell getprop sys.boot_completed) -join '')
"release=" + ((& "$ld\adb.exe" -s $d shell getprop ro.build.version.release) -join '')
"abi=" + ((& "$ld\adb.exe" -s $d shell getprop ro.product.cpu.abi) -join '')
"abilist64=" + ((& "$ld\adb.exe" -s $d shell getprop ro.product.cpu.abilist64) -join '')
"model=" + ((& "$ld\adb.exe" -s $d shell getprop ro.product.model) -join '')
"--- download ---"
$out = 'C:\px-signup\roblox.apk'
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36'
$url = 'https://data.winudf.com/APK/Y29tLnJvYmxveC5jbGllbnRfMjQwODZfYmQ4ZmE2YjM?_p=Y29tLnJvYmxveC5jbGllbnQ%3D&filename=Roblox_2.749.1427_APKPure.apk&full_size=242401381&is_hot=true&k=cf772e313e0f5a3fddc5c1dfd5e57f906b1e1848&package_name=com.roblox.client&source=web&token=1796961608-7baef62679-0-2b8d23ceac6b16f62db549c255f05927'
$res = & curl.exe -L -s -A $ua -e 'https://apkpure.com/' -o $out -w "%{http_code} %{size_download}" --noproxy '*' --max-time 900 $url
"result=$res"
if (Test-Path $out) { "size_mb=" + [math]::Round((Get-Item $out).Length/1MB,2) }
