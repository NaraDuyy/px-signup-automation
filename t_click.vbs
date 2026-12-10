Set sh = CreateObject("WScript.Shell")
sh.Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\px_fill.ps1 -Mode c:680,322,300 >> C:\px-signup\pxrun.out 2>&1", 0, False
