$ErrorActionPreference = 'SilentlyContinue'
"wscript procs=" + ((Get-Process wscript -ErrorAction SilentlyContinue) | Measure-Object).Count
$f = Get-Item 'C:\px-signup\mode.txt'
"attrs=" + $f.Attributes + " len=" + $f.Length + " mtime=" + $f.LastWriteTime.ToString('HH:mm:ss')
"read=" + (Get-Content 'C:\px-signup\mode.txt')
Set-Content -Path 'C:\px-signup\mode.txt' -Value 'open' -NoNewline -Encoding ASCII
"after_write=" + (Get-Content 'C:\px-signup\mode.txt')
"attrib_out:"
attrib 'C:\px-signup\mode.txt'
"client procs:"
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | ForEach-Object { "  pid=" + $_.Id + " session=" + $_.SessionId + " title=" + $_.MainWindowTitle + " hwnd=" + $_.MainWindowHandle }
"session1 procs:"
Get-Process | Where-Object { $_.SessionId -eq 1 -and $_.ProcessName -match 'Roblox|explorer' } | Select-Object -First 5 | ForEach-Object { "  " + $_.ProcessName + " " + $_.Id }
