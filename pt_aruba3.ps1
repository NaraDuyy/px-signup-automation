$out = 'C:\px-signup\aruba3.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
A ('line=[' + (((Get-Content 'C:\px-signup\nettify.txt' | Select-String -Pattern '^[^#]' | Select-Object -First 1 | ForEach-Object { ($_.Line -split '@')[-1] })) ) + ']')
Remove-Item 'C:\px-signup\shots\os2_*.png' -Force -ErrorAction SilentlyContinue
$u = 'ldza' + (Get-Random -Minimum 1000000 -Maximum 9999999)
$pw = 'Zq' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'ar'
A ("run user=$u idx=2 port=18080")
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File 'C:\px-signup\ld_signup_os.ps1' -U $u -P $pw -Idx 2 -ProxyPort 18080 2>&1 | Out-Null
A ('driver_rc=' + $LASTEXITCODE)
A '--- log ---'
A (((Get-Content 'C:\px-signup\pt20_2.out' -Tail 20 -ErrorAction SilentlyContinue)) -join "`r`n")
A '--- shots ---'
A (((Get-ChildItem 'C:\px-signup\shots\os2_*.png' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }) -join "`r`n"))
A ('relay_exit=' + (((& C:\Windows\System32\curl.exe -s -m 25 -x 'http://127.0.0.1:18080' https://api.ipify.org) 2>&1) -join ''))
(Get-Content $out -Raw)
