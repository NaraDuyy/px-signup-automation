Set fso = CreateObject("Scripting.FileSystemObject")
m = Trim(fso.OpenTextFile("C:\px-signup\rdpmode.txt", 1).ReadAll)
fso.OpenTextFile("C:\px-signup\rdp_marker.txt", 8, True).WriteLine Now & " mode=" & m
CreateObject("WScript.Shell").Run "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\rdp_open.ps1 -Mode " & m & " >> C:\px-signup\rdprun.out 2>&1", 0, False
