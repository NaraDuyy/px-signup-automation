$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
function Log($m) { Add-Content 'C:\px-signup\add7.log' ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
for ($i = 0; $i -lt 40; $i++) { if (-not (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)) { break }; Start-Sleep -Seconds 3 }
Log ('stopped boxes=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count))
foreach ($n in 4..10) {
    $dir = "C:\LDPlayer\LDPlayer9\vms\leidian$n"
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$n.config"
    Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item $cfg -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
    & $ld add --name "rb$n" | Out-Null
    $rc = $LASTEXITCODE
    Start-Sleep -Seconds 2
    $ok = Test-Path "$dir\leidian.vbox"
    if ($ok) {
        & $ld modify --index $n --cpu 2 --memory 2048 --resolution 720,1280,320 | Out-Null
        & $ld rename --index $n --title "rb$n" | Out-Null
    }
    Log "rb$n add_rc=$rc vbox=$ok"
}
Log 'ADD7_DONE'
& $ld list2
