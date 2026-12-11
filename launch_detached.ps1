param([int]$Idx = 2)
$cmd = 'cmd.exe /c ""C:\LDPlayer\LDPlayer9\ldconsole.exe" launch --index ' + $Idx + '"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\LDPlayer\LDPlayer9' }
"spawn=" + $r.ReturnValue + " pid=" + $r.ProcessId
