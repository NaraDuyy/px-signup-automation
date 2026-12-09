Get-CimInstance Win32_Process |
    Where-Object { $_.CommandLine -match 'cdp_loop\.bat|run_cdp_live\.py|webview2_host\.py|stealth_driver\.py' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 4
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{
    CommandLine      = 'cmd.exe /c C:\px-signup\cdp_loop.bat'
    CurrentDirectory = 'C:\px-signup'
}
"wmi rc=" + $r.ReturnValue + " pid=" + $r.ProcessId
