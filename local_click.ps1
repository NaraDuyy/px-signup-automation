param([int]$x, [int]$y, [int]$delay = 90)
Add-Type -Path 'C:\Users\ADMIN\Desktop\roblox-account-checker\ui3.dll'
[UI3]::DpiAware() | Out-Null
[UI3]::ClickVD($x, $y, $delay) | Out-Null
"clicked $x,$y"
