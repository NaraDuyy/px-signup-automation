$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
'--- ldconsole help ---'
((& $lc help 2>&1) -join "`n")
'--- vbox root refs idx17 ---'
$v = 'C:\LDPlayer\LDPlayer9\vms\leidian17\leidian.vbox'
if (Test-Path $v) { ((Get-Content $v -Raw) -split "`n" | Where-Object { $_ -match 'root|Root|Super' } | Select-Object -First 8) -join ' | ' } else { 'no vbox' }
