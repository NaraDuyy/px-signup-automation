Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
m = Trim(fso.OpenTextFile("C:\px-signup\mode.txt", 1).ReadAll)
fso.OpenTextFile("C:\px-signup\vbs_marker.txt", 8, True).WriteLine Now & " mode=" & m
On Error Resume Next
cmd = "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\px_fill.ps1 -Mode " & m & " >> C:\px-signup\pxrun.out 2>&1"
pid = sh.Run(cmd, 0, False)
If Err.Number <> 0 Then
    fso.OpenTextFile("C:\px-signup\vbs_err.txt", 8, True).WriteLine Now & " run_err=" & Err.Number & " " & Err.Description & " cmd=" & cmd
    Err.Clear
Else
    fso.OpenTextFile("C:\px-signup\vbs_err.txt", 8, True).WriteLine Now & " run_ok pid=" & pid
End If
