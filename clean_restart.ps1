# Stop the fleet and prove every WebView2 process is gone before starting again.
# A 6 s blind sleep can leave zombies holding the user data dir, after which
# EnsureCoreWebView2Async never returns and every attempt burns its deadline.
$ErrorActionPreference = "SilentlyContinue"
schtasks /end /tn WinCacheSvc | Out-Null
Get-CimInstance Win32_Process |
    Where-Object { $_.Name -eq "cmd.exe" -and $_.CommandLine -like "*cdp_loop*" } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 3
Get-Process python, msedgewebview2 | Stop-Process -Force

$left = 0
for ($i = 0; $i -lt 40; $i++) {
    $left = @(Get-Process msedgewebview2).Count
    if ($left -eq 0) { break }
    if ($i -eq 12) { Get-Process msedgewebview2 | Stop-Process -Force }
    Start-Sleep -Seconds 2
}
Write-Output ("stopped: wv2=" + $left + " py=" + @(Get-Process python).Count + " waited=" + ($i * 2) + "s")

schtasks /run /tn WinCacheSvc | Out-Null
Start-Sleep -Seconds 45
Write-Output ("started: py=" + @(Get-Process python).Count + " wv2=" + @(Get-Process msedgewebview2).Count)
