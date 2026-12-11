$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a connect $d | Out-Null
"=== device proxy state ==="
"global http_proxy = [" + ((& $a -s $d shell settings get global http_proxy) -join '') + "]"
"global_http_proxy_host = [" + ((& $a -s $d shell settings get global global_http_proxy_host) -join '') + "]"
"global_http_proxy_port = [" + ((& $a -s $d shell settings get global global_http_proxy_port) -join '') + "]"
"http_proxy prop = [" + ((& $a -s $d shell getprop net.http.proxy) -join '') + "]"
"=== guest ip / route ==="
(& $a -s $d shell ip route) | ForEach-Object { "  " + $_ }
"=== host proxies ==="
"winhttp:"; (netsh winhttp show proxy) | ForEach-Object { "  " + $_ }
$k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
$pe = (Get-ItemProperty $k -Name ProxyEnable).ProxyEnable
$ps = (Get-ItemProperty $k -Name ProxyServer).ProxyServer
"wininet ProxyEnable=" + $pe + " ProxyServer=" + $ps
"=== ldplayer config proxy keys ==="
$hit = Select-String -Path 'C:\LDPlayer\LDPlayer9\vms\config\*.config' -Pattern 'proxy' -SimpleMatch
if ($hit) { $hit | ForEach-Object { "  " + $_.Filename + ": " + $_.Line.Trim() } } else { "  none" }
"=== vaultproxies pool ==="
$lines = Get-Content 'C:\px-signup\proxy_vault.txt' -ErrorAction SilentlyContinue
"lines=" + ($lines | Measure-Object).Count
$tested = 0
foreach ($ln in $lines | Select-Object -First 4) {
    if ($ln -notmatch '@') { continue }
    $hostport = ($ln -split '@')[-1].Trim()
    $tested++
    $r1 = & curl.exe -s -o NUL -w '%{http_code}' --max-time 8 -x ("http://" + $ln.Trim()) 'https://api.ipify.org' 2>$null
    $r2 = & curl.exe -s --max-time 8 -x ("http://" + $ln.Trim()) 'https://api.ipify.org' 2>$null
    "  [$hostport] http_code=" + $r1 + " ip=" + $r2
}
"tested=$tested"
