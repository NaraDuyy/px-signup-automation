$out = 'C:\px-signup\hostpersist.txt'
'' | Set-Content $out
function A($m) { Add-Content $out $m }
foreach ($n in @('Proxy','WinCacheSvc','WinCacheRefresh','WinCacheRebuild','WinCacheRestart','WinCacheTrim')) {
    $t = Get-ScheduledTask -TaskName $n -ErrorAction SilentlyContinue
    if (-not $t) { A ("$n : absent"); continue }
    $act = ($t.Actions | ForEach-Object { ($_.Execute + ' ' + $_.Arguments) }) -join ' | '
    A ("$n : state=" + $t.State + " exec=" + $act.Substring(0, [Math]::Min(190, $act.Length)))
}
A '--- wait 60s ---'
Start-Sleep -Seconds 60
$p = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
A ('after60 wininet: enable=' + $p.ProxyEnable + ' server=[' + $p.ProxyServer + '] pac=[' + $p.AutoConfigURL + ']')
A ('after60 winhttp: ' + (((& netsh winhttp show proxy) 2>&1) -join ' ').Trim())
A ('after60 ip=' + (((& C:\Windows\System32\curl.exe -s -m 15 https://api.ipify.org) 2>&1) -join ''))
A ('after60 listeners=' + (((netstat -ano | Select-String ':8898|:8888' | Select-Object -First 3) -join ' ')).Trim())
(Get-Content $out -Raw)
