$ErrorActionPreference = 'SilentlyContinue'
"--- cold_refill.py head ---"
Get-Content 'C:\px-signup\cold_refill.py' -TotalCount 30 | ForEach-Object { "  " + ($_ -replace '[A-Za-z0-9]{24,}','<redacted>') }
"--- sub_log tail ---"
Get-Content 'C:\px-signup\sub_log.txt' -Tail 8 | ForEach-Object { "  " + ($_ -replace '[A-Za-z0-9]{24,}','<redacted>') }
"--- provider refs ---"
Select-String -Path 'C:\px-signup\*.py' -Pattern 'coldproxies|vaultproxies|api\.|getproxy' -ErrorAction SilentlyContinue | Select-Object -First 12 | ForEach-Object { "  " + (Split-Path $_.Path -Leaf) + ":" + $_.LineNumber + " " + ($_.Line.Trim() -replace '[A-Za-z0-9]{24,}','<redacted>') }
