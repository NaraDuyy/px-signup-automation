"--- processes ---"
Get-Process | Where-Object {$_.Name -like "*Roblox*"} | Select-Object Name,Id | Format-Table -AutoSize | Out-String
"--- paths ---"
foreach ($p in @("$env:LOCALAPPDATA\Roblox", "$env:PROGRAMFILES\Roblox", "${env:ProgramFiles(x86)}\Roblox", "$env:LOCALAPPDATA\Temp\Roblox")) { $p + " exists=" + (Test-Path $p) }
"--- task result ---"
(schtasks /query /tn px-roblox-install /v /fo list | Select-String "Last Result|Status") -join "; "
