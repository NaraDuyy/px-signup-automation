$c = 'cmd.exe /c "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\install1.ps1 >> C:\px-signup\install1.out 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c }
"spawn=$($r.ReturnValue)"
Start-Sleep -Seconds 30
Get-Content 'C:\px-signup\install1.out' -ErrorAction SilentlyContinue
