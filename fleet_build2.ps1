$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$log = 'C:\px-signup\build2.log'
Remove-Item $log -Force -ErrorAction SilentlyContinue
function Log($m) { Add-Content $log ((Get-Date).ToString('HH:mm:ss') + ' ' + $m) }
foreach ($i in 4..10) {
    $n = 'rb' + $i
    $dir = "C:\LDPlayer\LDPlayer9\vms\leidian$i"
    & $ld remove --name $n | Out-Null
    Start-Sleep -Seconds 2
    if (Test-Path $dir) { Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Seconds 1
    & $ld copy --name $n --from 2 | Out-Null
    Start-Sleep -Seconds 3
    $has = Test-Path "$dir\leidian.vbox"
    Log "built $n vbox=$has"
    if ($has) {
        & $ld modify --name $n --cpu 2 --memory 2048 | Out-Null
        & $ld modify --name $n --resolution 720,1280,320 | Out-Null
    }
}
Log 'BUILD2_DONE'
