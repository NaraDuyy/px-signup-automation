$ErrorActionPreference = 'SilentlyContinue'
$logs = Get-ChildItem "$env:LOCALAPPDATA\Roblox\logs\*.log" | Sort-Object LastWriteTime -Descending | Select-Object -First 6
"files:"
$logs | ForEach-Object { "  " + $_.Name + "  " + $_.Length }
"--- signup/auth endpoint lines ---"
$logs | ForEach-Object {
    Select-String -Path $_.FullName -Pattern 'signup|auth\.roblox|challenge' -SimpleMatch |
        Select-Object -First 12 |
        ForEach-Object { "  [" + $_.Filename + "] " + ($_.Line.Trim() -replace '\s+', ' ').Substring(0, [Math]::Min(220, ($_.Line.Trim() -replace '\s+',' ').Length)) }
}
