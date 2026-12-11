$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $ld launch --index 2
Start-Sleep -Seconds 12
(& $a connect 127.0.0.1:5559) | Out-Null
$ok = $false
for ($i = 0; $i -lt 30; $i++) {
    $b = (& $a -s 127.0.0.1:5559 shell getprop sys.boot_completed 2>$null) -join ''
    if ($b -match '1') { $ok = $true; break }
    Start-Sleep -Seconds 6
}
"booted=$ok"
if ($ok) {
    (& $a -s 127.0.0.1:5559 shell reboot -p 2>$null) | Out-Null
    Start-Sleep -Seconds 20
}
"box=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
"ui=" + ((Get-Process dnplayer -ErrorAction SilentlyContinue | Measure-Object).Count)
