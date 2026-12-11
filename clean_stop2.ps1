$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
function Log($m) { Add-Content 'C:\px-signup\rebuild4.log' ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
& $ld quit --index 2
for ($i = 0; $i -lt 30; $i++) {
    $b = Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'comment\s+leidian2' }
    if (-not $b) { break }
    Start-Sleep -Seconds 2
}
$still = Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'comment\s+leidian2' }
Log ("rb2_stopped=" + (-not $still))
if ($still) {
    Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 15
}
"---- vbox log tail ----"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log' -Tail 8
