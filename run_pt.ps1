$U = 'ptldz' + (Get-Random -Minimum 100000 -Maximum 999999)
$P = 'Px' + [guid]::NewGuid().ToString('N').Substring(0, 12)
Set-Content 'C:\px-signup\pt_last.txt' -Value ($U + ' ' + $P) -Encoding ASCII
$argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'C:\px-signup\ld_signup_pt.ps1', '-U', $U, '-P', $P, '-Adb', '127.0.0.1:5619', '-ProxyPort', '18081', '-Sess', 'p32', '-Rotate')
$p = Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -RedirectStandardOutput 'C:\px-signup\pt32.out' -RedirectStandardError 'C:\px-signup\pt32_err.out' -WindowStyle Hidden -PassThru
"started pid=$($p.Id) user=$U"
