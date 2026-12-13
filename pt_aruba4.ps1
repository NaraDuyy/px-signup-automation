$out = 'C:\px-signup\aruba4.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$f = 'C:\px-signup\relay_aw.py'
$raw = [System.IO.File]::ReadAllText($f)
if ($raw -match 'UP_HOST, UP_PORT = "na-dc\.vaultproxies\.com", 10808') {
    $raw = $raw -replace 'UP_HOST, UP_PORT = "na-dc\.vaultproxies\.com", 10808', 'UP_HOST, UP_PORT = "eu-1.nettify.xyz", 8080'
    [System.IO.File]::WriteAllText($f, $raw)
    A 'patched_relay_default=Aruba'
}
A ('line=' + ((Get-Content $f | Select-String 'UP_HOST, UP_PORT' | Select-Object -First 1).Line.Trim()))
foreach ($p in (Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue)) {
    if ($p.CommandLine -match 'relay_aw\.py' -and $p.CommandLine -match '18080') { A ('kill relay ' + $p.ProcessId); Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
}
Start-Sleep -Seconds 4
Remove-Item 'C:\px-signup\shots\os2_*.png' -Force -ErrorAction SilentlyContinue
$u = 'ldzb' + (Get-Random -Minimum 1000000 -Maximum 9999999)
$pw = 'Kx' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'am'
A ("run user=$u idx=2 port=18080")
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File 'C:\px-signup\ld_signup_os.ps1' -U $u -P $pw -Idx 2 -ProxyPort 18080 2>&1 | Out-Null
A ('driver_rc=' + $LASTEXITCODE)
A '--- log ---'
A (((Get-Content 'C:\px-signup\pt20_2.out' -Tail 16 -ErrorAction SilentlyContinue)) -join "`r`n")
A '--- shots ---'
A (((Get-ChildItem 'C:\px-signup\shots\os2_*.png' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }) -join "`r`n"))
A '--- relay ---'
A (((Get-Content 'C:\px-signup\relay_18080.log' -Tail 8) | ForEach-Object { $_ -replace '(https?://)[^@ ]*@', '$1***:***@' }) -join "`r`n")
(Get-Content $out -Raw)
