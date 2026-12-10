$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\q3.txt'
$l = @()
Get-PnpDevice -Class XnaComposite | ForEach-Object { $l += ("xna " + $_.Status + " " + $_.FriendlyName) }
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | ForEach-Object { $l += ("py " + $_.ProcessId + " " + $_.CommandLine) }
$l += "robfile=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$l += "wv2=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
$l | Out-File $out -Encoding ascii
