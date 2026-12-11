$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$ports = 5559, 5561, 5563, 5565, 5567, 5569, 5571, 5573, 5575
foreach ($p in $ports) {
    & $a connect "127.0.0.1:$p" | Out-Null
}
foreach ($p in $ports) {
    $d = "127.0.0.1:$p"
    $boot = (& $a -s $d shell getprop sys.boot_completed) -join ''
    $pkg = (& $a -s $d shell pm list packages com.roblox.client) -join ''
    "port=$p boot=$boot roblox=$(if ($pkg -match 'roblox') { 'yes' } else { 'NO' })"
}
