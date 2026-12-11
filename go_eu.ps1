$c1 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch4.ps1 -Adb 127.0.0.1:5559 -Port 18080 -Sess e1 -Count 4 -Rotate -Idx 2 -ResetEvery 99 -Up eu-dc.vaultproxies.com:10808'
$c2 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch4.ps1 -Adb 127.0.0.1:5561 -Port 18081 -Sess e2 -Count 4 -Rotate -Idx 3 -ResetEvery 99 -Up eu-dc.vaultproxies.com:10808'
$r1 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = ('cmd.exe /c "' + $c1 + ' >> C:\px-signup\go_e1.out 2>&1"') }
Start-Sleep -Seconds 6
$r2 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = ('cmd.exe /c "' + $c2 + ' >> C:\px-signup\go_e2.out 2>&1"') }
"b1=$($r1.ReturnValue) b2=$($r2.ReturnValue)"
