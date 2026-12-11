$ErrorActionPreference = 'SilentlyContinue'
function Kill { schtasks /end /tn px_cycle | Out-Null; Get-Process wscript,powershell -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID } | Stop-Process -Force; Start-Sleep -Seconds 2 }
function Run($m, $w) {
    Set-Content -Path 'C:\px-signup\mode.txt' -Value $m -NoNewline -Encoding ASCII
    schtasks /run /tn px_cycle | Out-Null
    Start-Sleep -Seconds $w
    "ran $m (${w}s)"
}
Remove-Item 'C:\px-signup\px_trace.txt' -ErrorAction SilentlyContinue
Kill
Run 'open' 12
Run 'c:682,340' 8
Run 'v:pastetest' 10
"--- trace ---"
Get-Content 'C:\px-signup\px_trace.txt'
"--- pxcycle.log tail ---"
Get-Content 'C:\px-signup\pxcycle.log' -Tail 12
"--- newest png ---"
Get-ChildItem 'C:\px-signup\*.png' | Sort-Object LastWriteTime -Descending | Select-Object -First 2 |
  ForEach-Object { "  " + $_.Name + " " + $_.Length + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
