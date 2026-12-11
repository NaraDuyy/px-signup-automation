Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
p = "C:\px-signup\instances.txt"
If fso.FileExists(p) Then
  Set f = fso.OpenTextFile(p, 1)
  Do While Not f.AtEndOfStream
    idx = Trim(f.ReadLine)
    If Len(idx) > 0 Then
      sh.Run "cmd /c C:\LDPlayer\LDPlayer9\ldconsole.exe launch --index " & idx & " >> C:\px-signup\ldlaunch_all.out 2>&1", 0, False
      WScript.Sleep 12000
    End If
  Loop
  f.Close
End If
WScript.Sleep 3600000
