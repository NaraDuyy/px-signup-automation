Set sh = CreateObject("WScript.Shell")
sh.Run "powershell -NoProfile -ExecutionPolicy Bypass -Command ""Get-Process cmd,powershell,conhost -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | ForEach-Object { try { $_.CloseMainWindow() | Out-Null } catch {} }""", 0, True
sh.Run "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\click.ps1 -Front -X 960 -Y 470 -Shot C:\px-signup\shot10.png", 0, False
