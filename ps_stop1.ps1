$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$out = 'C:\px-signup\stop1.txt'
$l = @()
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*run_cdp_live*' -or $_.CommandLine -like '*webview2_host*' -or $_.CommandLine -like '*stealth_driver*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; $l += "killed=" + $_.ProcessId }
Start-Sleep -Seconds 4
$l += "py_left=" + @(Get-Process python -ErrorAction SilentlyContinue).Count
Get-PnpDevice -Class XnaComposite | ForEach-Object { $l += ("xna " + $_.Status + " " + $_.InstanceId) }
$l += "roblox=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$l += "win90=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
[UI3]::DpiAware() | Out-Null
[UI3]::HideConsoles() | Out-Null
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\N0.png'); $g.Dispose(); $b.Dispose()
$l | Out-File $out -Encoding ascii
