Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'master2|run_batch4|ld_signup' } | ForEach-Object {
    "kill=$($_.ProcessId)"
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 3
"left=" + ((Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'master2|run_batch4|ld_signup' } | Measure-Object).Count)
$c = 'cmd.exe /c "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\master2.ps1 -Target 30 -PerRound 4 >> C:\px-signup\go_m2_run.out 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c }
"master2_spawn=$($r.ReturnValue)"
