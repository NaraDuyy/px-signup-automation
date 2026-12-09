$k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
Get-ItemProperty $k | Select-Object ProxyEnable, ProxyServer, AutoConfigURL, ProxyOverride | Format-List | Out-String -Width 200
"---netsh winhttp---"
netsh winhttp show proxy
"---adapters---"
Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -notlike '127.*' } |
    Select-Object IPAddress, InterfaceAlias, PrefixLength | Format-Table -AutoSize | Out-String -Width 120
"---routes---"
Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
    Select-Object NextHop, InterfaceAlias, RouteMetric | Format-Table -AutoSize | Out-String -Width 120
