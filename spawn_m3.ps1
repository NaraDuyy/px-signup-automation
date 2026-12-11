$c = 'cmd.exe /c "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\master2.ps1 -Target 30 -PerRound 6 >> C:\px-signup\go_m2_run.out 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c }
"master_spawn=$($r.ReturnValue)"
Start-Sleep -Seconds 20
Get-Content 'C:\px-signup\go_m2.out' -Tail 3 -ErrorAction SilentlyContinue
