$ErrorActionPreference = 'SilentlyContinue'
function Kill { schtasks /end /tn px_cycle | Out-Null; Get-Process wscript,powershell -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID } | Stop-Process -Force; Start-Sleep -Seconds 2 }
function Run($m, $w) {
    Set-Content -Path 'C:\px-signup\mode.txt' -Value $m -NoNewline -Encoding ASCII
    schtasks /run /tn px_cycle | Out-Null
    Start-Sleep -Seconds $w
}
Run 'c:640:336:300' 8
Run 'v:zqtest12345' 9
Run 'c:640:366:300' 8
Run 'v:TestPass123' 9
"--- log ---"
Get-Content 'C:\px-signup\pxcycle.log' -Tail 12
"--- newest png ---"
Get-ChildItem 'C:\px-signup\v_out.png','C:\px-signup\c_640_366.png' | Sort-Object LastWriteTime -Descending |
  ForEach-Object { "  " + $_.Name + " " + $_.Length + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
