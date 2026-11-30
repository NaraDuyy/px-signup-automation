"--- zip content ---"
Get-Content "C:\px-signup\rbxplayer.zip" -Raw
"--- roblox procs ---"
$p = Get-Process | Where-Object { $_.Name -like "*Roblox*" } | Select-Object -ExpandProperty Name
if ($p) { $p -join "," } else { "none" }
"--- temp roblox ---"
Get-ChildItem "$env:LOCALAPPDATA\Temp\Roblox" -Recurse -File -ErrorAction SilentlyContinue |
  Sort-Object LastWriteTime -Descending | Select-Object -First 3 |
  ForEach-Object { $_.FullName + " " + $_.Length }
