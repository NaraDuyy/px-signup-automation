$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\launch.txt'
function W([string]$m) { Add-Content -Path $LOG -Value $m -Encoding ascii }
function Shot([string]$p) {
  [UI3]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($p); $g.Dispose(); $b.Dispose()
}
Remove-Item $LOG -Force
W ("dpi=" + [UI3]::DpiAware())
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*run_cdp_live*' -or $_.CommandLine -like '*webview2_host*' -or $_.CommandLine -like '*stealth_driver*' -or $_.CommandLine -like '*vg_srv*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; W ("killed=" + $_.ProcessId) }
Get-Process RobloxPlayerBeta, RobloxCrashHandler, msedgewebview2, msedge, cmd -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 7
W ("xna=" + ((Get-PnpDevice -Class XnaComposite -ErrorAction SilentlyContinue | Select-Object -First 1).Status))
$dat = "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat"
if (Test-Path $dat) { Move-Item $dat ($dat + '.bak_' + (Get-Date -Format 'HHmmss')) -Force; W "dat_moved" }
Start-Process 'roblox-player:1+launchmode:signup'
for ($i = 0; $i -lt 45; $i++) {
    if ([UI3]::FindWindowByClass('WINDOWSCLIENT') -ne [IntPtr]::Zero) { break }
    Start-Sleep -Seconds 1
}
W "waited=$i"
Start-Sleep -Seconds 10
W ("fg=" + [UI3]::Activate('WINDOWSCLIENT'))
[UI3]::Maximize('WINDOWSCLIENT')
Start-Sleep -Milliseconds 1800
W ("rect=" + [UI3]::RectOf('WINDOWSCLIENT'))
Shot 'C:\px-signup\L1.png'
W "end"
