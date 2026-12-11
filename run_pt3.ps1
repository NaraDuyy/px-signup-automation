$U = 'ptldz' + (Get-Random -Minimum 100000 -Maximum 999999)
$P = 'Px' + [guid]::NewGuid().ToString('N').Substring(0, 12)
Set-Content 'C:\px-signup\pt_last.txt' -Value ($U + ' ' + $P) -Encoding ASCII
$inner = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\ld_signup_pt.ps1 -U ' + $U + ' -P ' + $P + ' -Adb 127.0.0.1:5619 -ProxyPort 18082 -Sess p33 -Rotate -MapOnly > C:\px-signup\pt33.out 2>&1'
$cmd = 'cmd.exe /c "' + $inner + '"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\px-signup' }
"rc=$($r.ReturnValue) pid=$($r.ProcessId) user=$U"
