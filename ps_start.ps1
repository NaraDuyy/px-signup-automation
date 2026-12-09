$ErrorActionPreference = "Continue"
# kill whatever is left from the dead sessions
Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" |
    Where-Object { $_.CommandLine -match 'cdp_loop\.bat' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
    Where-Object { $_.CommandLine -match 'run_cdp_live\.py|webview2_host\.py|stealth_driver\.py' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 2
# WMI creates the process under WmiPrvSE, outside this SSH session's job --
# Start-Process children were being killed the moment the session closed
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{
    CommandLine      = 'cmd.exe /c C:\px-signup\cdp_loop.bat'
    CurrentDirectory = 'C:\px-signup'
}
Write-Output ("wmi rc=" + $r.ReturnValue + " pid=" + $r.ProcessId)
