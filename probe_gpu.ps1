"vm3d=" + (Get-Service vm3dservice -ErrorAction SilentlyContinue).Status
(Get-CimInstance Win32_VideoController | Select-Object -First 1 Name,DriverVersion,VideoModeDescription | Format-List | Out-String).Trim()
"--- roblox logs dir ---"
$d = "$env:LOCALAPPDATA\Roblox\logs"
"exists=" + (Test-Path $d)
if (Test-Path $d) { Get-ChildItem $d -File | Sort-Object LastWriteTime -Descending | Select-Object -First 2 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String }
"--- app errors (last 5) ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Level=2; StartTime=(Get-Date).AddMinutes(-30)} -MaxEvents 5 -ErrorAction SilentlyContinue |
  ForEach-Object { $_.TimeCreated.ToString("HH:mm:ss") + " " + $_.ProviderName + ": " + ($_.Message -split "`n")[0] }
