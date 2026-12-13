$out = 'C:\px-signup\hostdirect.txt'
'' | Set-Content $out
function A($m) { Add-Content $out $m }
A '--- before ---'
A ('winhttp: ' + (((& netsh winhttp show proxy) 2>&1) -join ' ').Trim())
$p = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
A ('wininet: enable=' + $p.ProxyEnable + ' server=' + $p.ProxyServer + ' pac=' + $p.AutoConfigURL)
A ('listeners: ' + (((netstat -ano | Select-String ':8898|:8888' | Select-Object -First 4) -join ' ')).Trim())
A ('tasks: ' + (((Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'proxy|cache|wincache' } | Select-Object -ExpandProperty TaskName) -join ', ')))
A ('svc: ' + (((Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'WinCache|proxy' } | ForEach-Object { $_.Name + '=' + $_.Status }) -join ', ')))
# --- reset ---
(& netsh winhttp reset proxy) 2>&1 | Out-Null
$k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
Set-ItemProperty $k -Name ProxyEnable -Value 0 -Type DWord
Set-ItemProperty $k -Name ProxyServer -Value '' -Type String
Remove-ItemProperty $k -Name AutoConfigURL -ErrorAction SilentlyContinue
$ck = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings\Connections'
$b = (Get-ItemProperty $ck -ErrorAction SilentlyContinue).DefaultConnectionSettings
if ($b -and $b.Length -ge 9) {
    $b[8] = $b[8] -band 0xFD
    Set-ItemProperty $ck -Name DefaultConnectionSettings -Value $b -Type Binary
}
Start-Sleep -Seconds 6
A '--- after ---'
A ('winhttp: ' + (((& netsh winhttp show proxy) 2>&1) -join ' ').Trim())
$p2 = Get-ItemProperty $k -ErrorAction SilentlyContinue
A ('wininet: enable=' + $p2.ProxyEnable + ' server=[' + $p2.ProxyServer + '] pac=[' + $p2.AutoConfigURL + ']')
$b2 = (Get-ItemProperty $ck -ErrorAction SilentlyContinue).DefaultConnectionSettings
A ('blob8=' + $b2[8] + ' len=' + $b2.Length)
A '--- egress ---'
A ('ip=' + (((& C:\Windows\System32\curl.exe -s -m 20 https://api.ipify.org) 2>&1) -join ''))
A ('roblox=' + (((& C:\Windows\System32\curl.exe -s -m 20 -o NUL -w '%{http_code}' https://www.roblox.com) 2>&1) -join ''))
A ('google=' + (((& C:\Windows\System32\curl.exe -s -m 20 -o NUL -w '%{http_code}' https://www.google.com) 2>&1) -join ''))
A ('authval=' + (((& C:\Windows\System32\curl.exe -s -m 20 -o NUL -w '%{http_code}' 'https://auth.roblox.com/v1/usernames/validate?username=test12345&birthday=2005-02-02T00:00:00.000Z') 2>&1) -join ''))
(Get-Content $out -Raw)
