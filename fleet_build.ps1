$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$log = 'C:\px-signup\build.log'
Remove-Item $log -Force -ErrorAction SilentlyContinue
function R($m) { Add-Content $log ((Get-Date).ToString('HH:mm:ss') + ' ' + $m) }
foreach ($i in 4..10) {
    $n = 'rb' + $i
    & $ld remove --name $n | Out-Null
    Start-Sleep -Seconds 2
    & $ld copy --name $n --from 2 | Out-Null
    Start-Sleep -Seconds 2
    & $ld modify --name $n --cpu 2 --memory 2048 | Out-Null
    & $ld modify --name $n --resolution 720,1280,320 | Out-Null
    $has = Test-Path ("C:\LDPlayer\LDPlayer9\vms\leidian" + $i + "\leidian.vbox")
    R "built $n vbox=$has rc=$LASTEXITCODE"
}
R 'BUILD_DONE'
