' Run the command in argument 0 with no window (scheduled .bat tasks).
Set sh = CreateObject("WScript.Shell")
If WScript.Arguments.Count > 0 Then
    sh.Run WScript.Arguments(0), 0, False
End If
