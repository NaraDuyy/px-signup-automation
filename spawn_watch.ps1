$c = 'cmd.exe /c "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\watch_extra.ps1 >> C:\px-signup\go_extra.out 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c }
"watch_spawn=$($r.ReturnValue)"
$c2 = 'cmd.exe /c "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\launch1.ps1 >> C:\px-signup\launch1.out 2>&1"'
$r2 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c2 }
"rb1_spawn=$($r2.ReturnValue)"
