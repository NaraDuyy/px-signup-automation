$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in @(2,3,12,17,30)) {
    $d = '127.0.0.1:' + (5555 + 2 * $i)
    (& $a connect $d) | Out-Null
    $id = ((& $a -s $d shell id) -join ' ')
    "idx=$i dev=$d id=$id"
}
'--- leidian2 keys ---'
$p2 = 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config'
((Get-Content $p2 -Raw | ConvertFrom-Json).PSObject.Properties | Where-Object { $_.Name -match 'root|adb' } | ForEach-Object { $_.Name + '=' + $_.Value }) -join ' ; '
'--- leidian17 keys ---'
$p17 = 'C:\LDPlayer\LDPlayer9\vms\config\leidian17.config'
((Get-Content $p17 -Raw | ConvertFrom-Json).PSObject.Properties | Where-Object { $_.Name -match 'root|adb' } | ForEach-Object { $_.Name + '=' + $_.Value }) -join ' ; '
