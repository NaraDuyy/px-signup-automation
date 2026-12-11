$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $a connect 127.0.0.1:5559 | Out-Null
for ($i = 0; $i -lt 20; $i++) {
    $b = (& $a -s 127.0.0.1:5559 shell getprop sys.boot_completed 2>$null) -join ''
    if ($b -match '1') { break }
    Start-Sleep -Seconds 6
}
"rb2_boot=$b"
(& $a -s 127.0.0.1:5559 shell reboot -p 2>$null) | Out-Null
for ($i = 0; $i -lt 20; $i++) {
    if (-not (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Seconds 3
}
"boxes_after_stop=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian3\player_life' -Force -ErrorAction SilentlyContinue
$cmd = 'cmd.exe /c "C:\LDPlayer\LDPlayer9\dnplayer.exe index=3 > C:\px-signup\dn3_out.txt 2>&1"'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\LDPlayer\LDPlayer9' } | Out-Null
Start-Sleep -Seconds 75
"boxes_now=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | ForEach-Object { "port " + $_.LocalPort }
"leidian3_log=" + (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian3\Logs\VBox.log')
