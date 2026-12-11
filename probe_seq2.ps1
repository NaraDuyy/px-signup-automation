$ErrorActionPreference = 'SilentlyContinue'
$vbs = @(
  'Set fso = CreateObject("Scripting.FileSystemObject")',
  'Set sh = CreateObject("WScript.Shell")',
  'm = Trim(fso.OpenTextFile("C:\px-signup\mode.txt", 1).ReadAll)',
  'fso.OpenTextFile("C:\px-signup\vbs_marker.txt", 8, True).WriteLine Now & " mode=" & m',
  'sh.Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\px_fill.ps1 -Mode " & m & " >> C:\px-signup\pxrun.out 2>&1", 0, False'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
function Kill { schtasks /end /tn px_cycle | Out-Null; Get-Process wscript,powershell -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID } | Stop-Process -Force; Start-Sleep -Seconds 2 }
function Run($m, $w) {
    Set-Content -Path 'C:\px-signup\mode.txt' -Value $m -NoNewline -Encoding ASCII
    schtasks /run /tn px_cycle | Out-Null
    Start-Sleep -Seconds $w
    "ran $m (${w}s)  mode_now=" + (Get-Content 'C:\px-signup\mode.txt')
}
Remove-Item 'C:\px-signup\px_trace.txt' -ErrorAction SilentlyContinue
Kill
Run 'open' 14
Run 'c:682,340' 8
Run 'v:pastetest' 10
"--- trace ---"
Get-Content 'C:\px-signup\px_trace.txt'
"--- pxcycle.log tail ---"
Get-Content 'C:\px-signup\pxcycle.log' -Tail 14
"--- newest png ---"
Get-ChildItem 'C:\px-signup\*.png' | Sort-Object LastWriteTime -Descending | Select-Object -First 3 |
  ForEach-Object { "  " + $_.Name + " " + $_.Length + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
