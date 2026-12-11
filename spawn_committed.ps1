$cmd = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_committed.ps1 >> C:\px-signup\committed_dc.out 2>&1'
$p = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd }
"spawn_rc=$($p.ReturnValue)"
Start-Sleep -Seconds 8
Get-Content 'C:\px-signup\committed_dc.out' -Tail 5 -ErrorAction SilentlyContinue
