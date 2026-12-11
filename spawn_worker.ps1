param([int]$Idx, [int]$Adb, [int]$Port, [int]$Line = 1, [int]$Max = 2, [switch]$NoProxy)
$inner = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\ld_worker.ps1 -Idx ' + $Idx + ' -Adb ' + $Adb + ' -ProxyPort ' + $Port + ' -MaxAccts ' + $Max + ' -Line ' + $Line
if ($NoProxy) { $inner = $inner + ' -NoProxy' }
$cmd = 'cmd.exe /c "' + $inner + ' >> C:\px-signup\w' + $Idx + '_out.log 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\px-signup' }
"worker$Idx spawn=" + $r.ReturnValue + " pid=" + $r.ProcessId
