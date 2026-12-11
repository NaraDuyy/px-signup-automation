$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $a connect 127.0.0.1:5559 | Out-Null
$b2 = (& $a -s 127.0.0.1:5559 shell getprop sys.boot_completed 2>$null) -join ''
"rb2_boot=$b2"
Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian3\player_life' -Force -ErrorAction SilentlyContinue
$cmd = 'cmd.exe /c "C:\LDPlayer\LDPlayer9\dnplayer.exe index=3 > C:\px-signup\dn3_out.txt 2>&1"'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\LDPlayer\LDPlayer9' } | Out-Null
Start-Sleep -Seconds 75
"boxes=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | ForEach-Object { "port " + $_.LocalPort }
"--- dn3_out ---"
if (Test-Path 'C:\px-signup\dn3_out.txt') { Get-Content 'C:\px-signup\dn3_out.txt' -Tail 15 }
