$c = 'cmd.exe /c "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\master2.ps1 -Target 30 -PerRound 6 >> C:\px-signup\go_m2_run.out 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c }
"master_spawn=$($r.ReturnValue)"
$c1 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch4.ps1 -Adb 127.0.0.1:5559 -Port 18080 -Sess r1 -Count 6 -Rotate -Idx 2'
$c2 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch4.ps1 -Adb 127.0.0.1:5561 -Port 18081 -Sess r2 -Count 6 -Rotate -Idx 3'
$r1 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = ('cmd.exe /c "' + $c1 + ' >> C:\px-signup\go_r1.out 2>&1"') }
Start-Sleep -Seconds 6
$r2 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = ('cmd.exe /c "' + $c2 + ' >> C:\px-signup\go_r2.out 2>&1"') }
"b1=$($r1.ReturnValue) b2=$($r2.ReturnValue)"
