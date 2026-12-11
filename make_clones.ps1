$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$log = 'C:\px-signup\clone.log'
foreach ($i in 4..10) {
    $n = 'rb' + $i
    & $ld copy --name $n --from 2
    Add-Content $log ((Get-Date).ToString('HH:mm:ss') + " made $n rc=$LASTEXITCODE")
}
Add-Content $log 'CLONES_DONE'
