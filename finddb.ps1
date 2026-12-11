"--- db/sqlite files ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9' -Recurse -File -Include *.db,*.sqlite,*.sqlite3,*.s3db -ErrorAction SilentlyContinue | Select-Object -First 20 | ForEach-Object { "$($_.FullName) $($_.Length)" }
"--- vms root ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms' -File | ForEach-Object { "$($_.Name) $($_.Length)" }
"--- root of install (top 25) ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9' -File | Select-Object -First 25 | ForEach-Object { "$($_.Name) $($_.Length)" }
