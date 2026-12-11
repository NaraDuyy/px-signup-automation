Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
On Error Resume Next
p1 = sh.Run("cmd /c echo hello > C:\px-signup\t_echo.txt", 0, False)
fso.OpenTextFile("C:\px-signup\vbs_err.txt", 8, True).WriteLine Now & " echo_pid=" & p1 & " err=" & Err.Number & " " & Err.Description
Err.Clear
p2 = sh.Run("C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoProfile -Command \"Get-Date | Out-File C:\px-signup\t_ps.txt\"", 0, False)
fso.OpenTextFile("C:\px-signup\vbs_err.txt", 8, True).WriteLine Now & " ps_pid=" & p2 & " err=" & Err.Number & " " & Err.Description
