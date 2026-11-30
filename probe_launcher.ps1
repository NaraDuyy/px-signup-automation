Get-Process RobloxPlayerLauncher -ErrorAction SilentlyContinue |
  ForEach-Object {
    "pid=" + $_.Id + " started=" + $_.StartTime.ToString("HH:mm:ss") +
    " responding=" + $_.Responding + " cpu=" + [math]::Round($_.CPU,1) +
    " title='" + $_.MainWindowTitle + "'"
  }
"--- sessions ---"
(Get-Process RobloxPlayerLauncher -ErrorAction SilentlyContinue | ForEach-Object { $_.SessionId }) -join ","
"--- iexplore/dialog windows ---"
Get-Process | Where-Object { $_.MainWindowTitle -ne "" } | Select-Object -First 8 Name,MainWindowTitle | Format-Table -AutoSize | Out-String
