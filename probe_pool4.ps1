$ErrorActionPreference = 'SilentlyContinue'
$lines = Get-Content 'C:\px-signup\proxy_vault.txt' | Where-Object { $_.Trim() -ne '' }
$l = $lines[0].Trim()
"--- verbose through pool (masked) ---"
$v = & curl.exe -v -s -o NUL -x $l --max-time 20 'https://api.ipify.org' 2>&1
($v | Select-Object -First 18) | ForEach-Object { "  " + ($_ -replace '//[^@/\s]+@','//***:***@') }
"--- candidate pool files ---"
Get-ChildItem 'C:\px-signup' -File | Where-Object { $_.Length -gt 5000 -and $_.Extension -eq '.txt' } | Sort-Object Length -Descending | Select-Object -First 12 | ForEach-Object { "  " + $_.Name + " " + $_.Length }
"--- driver procs ---"
(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Measure-Object).Count
"--- refill tasks ---"
(schtasks /query /fo csv | ConvertFrom-Csv | Where-Object { $_.TaskName -match 'proxy|refill|px' } | ForEach-Object { "  " + $_.TaskName + " | " + $_.Status })
