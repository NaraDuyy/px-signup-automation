$ErrorActionPreference = 'SilentlyContinue'
function Kill { schtasks /end /tn px_cycle | Out-Null; Get-Process wscript,powershell -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID } | Stop-Process -Force; Start-Sleep -Seconds 2 }
function Run($m, $w) {
    Set-Content -Path 'C:\px-signup\mode.txt' -Value $m -NoNewline -Encoding ASCII
    schtasks /run /tn px_cycle | Out-Null
    Start-Sleep -Seconds $w
}
Kill
Run 'c:678,426,400' 9
Run 'c:700,440,400' 9
Run 'c:660,410,400' 9
"--- log ---"
Get-Content 'C:\px-signup\pxcycle.log' -Tail 10
"--- pngs ---"
Get-ChildItem 'C:\px-signup\c_*.png' | Sort-Object LastWriteTime -Descending | Select-Object -First 3 |
  ForEach-Object { "  " + $_.Name + " " + $_.Length + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
