$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$log = 'C:\px-signup\prep.log'
foreach ($i in 3..10) {
    & $ld modify --index $i --cpu 2 --memory 2048
    & $ld modify --index $i --resolution 720,1280,320
    Add-Content $log ((Get-Date).ToString('HH:mm:ss') + " modified $i rc=$LASTEXITCODE")
}
foreach ($i in 3..10) {
    & $ld launch --index $i
    Add-Content $log ((Get-Date).ToString('HH:mm:ss') + " launched $i rc=$LASTEXITCODE")
    Start-Sleep -Seconds 2
}
Add-Content $log 'PREP_DONE'
