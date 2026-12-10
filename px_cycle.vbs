Set fso = CreateObject("Scripting.FileSystemObject")
m = Trim(fso.OpenTextFile("C:\px-signup\mode.txt", 1).ReadAll)
fso.OpenTextFile("C:\px-signup\vbs_marker.txt", 8, True).WriteLine Now & " mode=" & m
CreateObject("WScript.Shell").Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\px_fill.ps1 -Mode " & m & " >> C:\px-signup\pxrun.out 2>&1", 0, False
