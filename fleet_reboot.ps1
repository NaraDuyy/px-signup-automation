$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25)
foreach ($i in $slots) {
    $dev = '127.0.0.1:' + (5555 + (2 * $i))
    & $adm connect $dev 2>&1 | Out-Null
    & $adm -s $dev shell wm size reset 2>&1 | Out-Null
    & $adm -s $dev shell am force-stop com.roblox.client 2>&1 | Out-Null
    & $adm -s $dev shell reboot 2>&1 | Out-Null
}
'rebooted=' + $slots.Count
Start-Sleep -Seconds 20
# bring up the two slots that never started
foreach ($i in @(26, 27)) { & $ld launch --index $i 2>&1 | Out-Null; Start-Sleep -Seconds 4 }
'launch_extra=26,27'
