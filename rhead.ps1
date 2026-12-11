$i = 0
Get-Content 'C:\px-signup\relay_aw.py' -TotalCount 20 | ForEach-Object { $i++; "$i| $_" }
"--- size ---"
(Get-Item 'C:\px-signup\relay_aw.py').Length
