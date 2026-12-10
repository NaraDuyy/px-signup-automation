param([string]$Bat = 'cdp_loop_tpl9b.bat', [string]$KillPlayer = 'no')
$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\bump.txt'
$lines = @()
$py = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live' })
$lines += "py_kill=" + $py.Count
foreach ($x in $py) { Stop-Process -Id $x.ProcessId -Force }
Start-Sleep -Seconds 2
$w = @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue)
$lines += "wv_kill=" + $w.Count
$w | Stop-Process -Force
if ($KillPlayer -eq 'yes') {
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "player_killed"
}
Start-Sleep -Seconds 5
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = "cmd.exe /c C:\px-signup\$Bat" }
$lines += "wmi_rc=" + $r.ReturnValue + " pid=" + $r.ProcessId
$lines | Out-File $out -Encoding ascii
