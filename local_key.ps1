param([int]$vk = 0x0D)
Add-Type -Path 'C:\Users\ADMIN\Desktop\roblox-account-checker\ui3.dll'
[UI3]::DpiAware() | Out-Null
[UI3]::Activate('TSC_POPUP_PARENT_WNDCLASS') | Out-Null
Start-Sleep -Milliseconds 500
[UI3]::Key($vk)
"sent vk=$vk"
