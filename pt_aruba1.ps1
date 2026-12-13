$out = 'C:\px-signup\aruba1.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
# keep the DC line, put the Aruba line back in the file relay_aw.py actually reads
Copy-Item 'C:\px-signup\nettify.txt' 'C:\px-signup\nettify_vp.bak' -Force
Copy-Item 'C:\px-signup\nettify.bak.txt' 'C:\px-signup\nettify.txt' -Force
A ('relay line now: ' + ((Get-Content 'C:\px-signup\nettify.txt' -First 1).Split('@')[1]))
# stop relays on 18080
Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*--port 18080*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
$u = 'ldzar' + (Get-Random -Minimum 10000 -Maximum 99999)
$pw = 'Ar' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'zq'
Add-Content 'C:\px-signup\ld_accounts_os.txt' ($u + ' ' + $pw)
A ("run user=$u idx=17 port=18080")
$o = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File 'C:\px-signup\ld_signup_os.ps1' -U $u -P $pw -Idx 17 -ProxyPort 18080 2>&1 | Out-String
A ('driver_out=' + ($o -replace "`r?`n", ' ').Substring(0, [Math]::Min(160, $o.Length)))
A '--- log ---'
foreach ($l in (Get-Content 'C:\px-signup\pt20_17.out' -ErrorAction SilentlyContinue)) { A ('  ' + $l) }
A '--- relay exit ---'
A ('exit=' + (((& C:\Windows\System32\curl.exe -s -m 20 -x 'http://127.0.0.1:18080' https://api.ipify.org) 2>&1) -join ''))
(Get-Content $out -Raw)
