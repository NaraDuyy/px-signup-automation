$ErrorActionPreference = 'SilentlyContinue'
"--- txt files in C:\px-signup ---"
Get-ChildItem 'C:\px-signup' -Filter *.txt | Sort-Object Length -Descending | Select-Object -First 10 | ForEach-Object { "  " + $_.Name + " " + $_.Length }
"--- proxy files elsewhere ---"
Get-ChildItem 'C:\' -Depth 2 -Filter 'proxy*.txt' -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch 'Windows|Program Files' } | ForEach-Object { "  " + $_.FullName + " " + $_.Length }
"--- driver references ---"
Select-String -Path 'C:\px-signup\*.py' -Pattern 'proxy\.txt|proxy_file|PROXY_FILE|proxy_path' -ErrorAction SilentlyContinue | Select-Object -First 8 | ForEach-Object { "  " + (Split-Path $_.Path -Leaf) + ":" + $_.LineNumber + " " + $_.Line.Trim() }
"--- listening 8898 ---"
(netstat -ano | Select-String ':8898') | ForEach-Object { "  " + $_.Line.Trim() }
