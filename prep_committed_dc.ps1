$ErrorActionPreference = 'Continue'
# 1) keep the dead nettify list out of the way
if (Test-Path 'C:\px-signup\nettify.txt') { Copy-Item 'C:\px-signup\nettify.txt' 'C:\px-signup\nettify.bak.txt' -Force }
# 2) DC line in the exact shape relay_aw expects (user:pass@host:port with -session-)
$cred = (Get-Content 'C:\px-signup\vp_new.txt' -Raw).Trim()
$user, $pw = $cred.Split(':', 2)
Set-Content 'C:\px-signup\nettify.txt' -Value ($user + '-session-sess01:' + $pw + '@na-dc.vaultproxies.com:10808') -Encoding ASCII
"line_written_for=" + $user
# 3) point the committed relay at the DC gateway (constants only)
$f = 'C:\px-signup\relay_aw.py'
$src = Get-Content $f -Raw
$src = $src -replace 'UP_HOST, UP_PORT = "eu-1\.nettify\.xyz", 8080', 'UP_HOST, UP_PORT = "na-dc.vaultproxies.com", 10808'
Set-Content $f -Value $src -Encoding ASCII
(Select-String -Path $f -Pattern 'UP_HOST, UP_PORT').Line
# 4) free port 18080 (stop my temporary relay)
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'relay_vp' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; "killed_relay_vp=$($_.ProcessId)" }
Start-Sleep -Seconds 2
"listen_18080=" + ((Get-NetTCPConnection -LocalPort 18080 -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count)
# 5) rb2 up?
$c = & 'C:\LDPlayer\LDPlayer9\adb.exe' connect 127.0.0.1:5559 2>&1
$b = (& 'C:\LDPlayer\LDPlayer9\adb.exe' -s 127.0.0.1:5559 shell getprop sys.boot_completed) -join ''
"boot_completed=$b"
