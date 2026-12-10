Set sh = CreateObject("WScript.Shell")
sh.Run "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\px_fill.ps1 -Mode shot", 0, False
