$ErrorActionPreference = 'SilentlyContinue'
$rows = schtasks /query /fo csv
$rows | ConvertFrom-Csv | Where-Object { $_.TaskName -like '*px*' } |
    Select-Object TaskName, Status | Format-Table -AutoSize | Out-String -Width 120
"--- pxrun.out tail ---"
Get-Content 'C:\px-signup\pxrun.out' -Tail 12
