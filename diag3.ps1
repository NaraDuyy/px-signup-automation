"--- sessions ---"
qwinsta
"--- recent app errors ---"
Get-WinEvent -FilterHashtable @{ LogName = 'Application'; StartTime = (Get-Date).AddMinutes(-25); Level = 2 } -ErrorAction SilentlyContinue |
    Select-Object -First 8 |
    ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) src=$($_.ProviderName) id=$($_.Id) :: " + ($_.Message -replace "`r`n", ' ').Substring(0, [Math]::Min(220, ($_.Message -replace "`r`n", ' ').Length)) }
"--- ld dir logs ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9' -Recurse -Include '*.log', '*.txt' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-40) } | Select-Object -First 10 | ForEach-Object { $_.FullName + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }
