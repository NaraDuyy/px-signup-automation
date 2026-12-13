$out = 'C:\px-signup\geo11.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& schtasks /run /tn ld2boot) 2>&1 | Out-Null
Start-Sleep -Seconds 35
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
A ('log=' + (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log'))
if (-not (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log')) {
    A ('launch_direct=[' + (((& $lc launch --index 2) 2>&1) -join ' ') + '] rc=' + $LASTEXITCODE)
    Start-Sleep -Seconds 30
    A ('boxes2=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
    A ('log2=' + (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log'))
}
Start-Sleep -Seconds 45
(& $a connect $d) 2>&1 | Out-Null
Start-Sleep -Seconds 10
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim() -replace '\s+', ' '))
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '') + ' | ' + ((& $a -s $d shell wm density 2>&1) -join '')))
(Get-Content $out -Raw)
