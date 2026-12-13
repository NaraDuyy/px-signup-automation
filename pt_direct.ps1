$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$out = 'C:\px-signup\direct.txt'
'' | Set-Content $out
$devs = @()
foreach ($l in (& $a devices 2>&1)) {
    if ($l -match '^(127\.0\.0\.1:\d+)\s+device') { $devs += $Matches[1] }
}
Add-Content $out ('devs=' + $devs.Count)
foreach ($d in $devs) {
    (& $a -s $d shell settings put global http_proxy ':0') 2>&1 | Out-Null
    (& $a -s $d shell settings delete global global_http_proxy_host) 2>&1 | Out-Null
    (& $a -s $d shell settings delete global global_http_proxy_port) 2>&1 | Out-Null
    (& $a -s $d shell settings delete global global_http_proxy_exclusion_list) 2>&1 | Out-Null
    $v = ((& $a -s $d shell settings get global http_proxy) 2>&1) -join ''
    $h = ((& $a -s $d shell settings get global global_http_proxy_host) 2>&1) -join ''
    Add-Content $out ("$d proxy=" + $v.Trim() + " host=" + $h.Trim())
}
Add-Content $out '--- host egress ---'
Add-Content $out ('winhttp: ' + (((& netsh winhttp show proxy) 2>&1) -join ' ').Trim())
$p = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
Add-Content $out ('wininet ProxyEnable=' + $p.ProxyEnable + ' ProxyServer=' + $p.ProxyServer)
Add-Content $out '--- relays still running ---'
$rl = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*relay_aw*' })
Add-Content $out ('relay_count=' + $rl.Count)
(Get-Content $out -Raw)
