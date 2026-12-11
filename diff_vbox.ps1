"==== rb3 vbox (working) ===="
Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian3\leidian.vbox' -Raw
"==== diff rb3 vs rb4 ===="
$a = Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian3\leidian.vbox'
$b = Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian4\leidian.vbox'
Compare-Object $a $b | ForEach-Object { $_.SideIndicator + ' ' + $_.InputObject }
"==== box cpu per instance ===="
Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" | ForEach-Object {
    $cl = $_.CommandLine
    if ($cl -match 'comment\s+(\S+)') { $n = $matches[1] } else { $n = '?' }
    "$n pid=$($_.ProcessId)"
}
"==== leidian4 vbox log tail ===="
if (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian4\Logs\VBox.log') { Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian4\Logs\VBox.log' -Tail 12 }
