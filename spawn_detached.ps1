param([string]$Script = 'C:\px-signup\make_clones.ps1', [string]$Out = 'C:\px-signup\clone_out.log')
$cmd = 'cmd.exe /c ""C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File ' + $Script + ' >> ' + $Out + ' 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\px-signup' }
Write-Output ("spawn=" + $r.ReturnValue + " pid=" + $r.ProcessId)
