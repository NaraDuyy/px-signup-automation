$c = 'cmd.exe /c "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\master30.ps1 >> C:\px-signup\go_master.out 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c }
"master_spawn=$($r.ReturnValue)"
