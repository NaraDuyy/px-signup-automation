$U = (Get-Content 'C:\px-signup\pt_last.txt').Split(' ')[0]
$lines = Get-Content 'C:\px-signup\ld_signup.log' | Where-Object { $_ -like ('*' + $U + '*') }
Set-Content 'C:\px-signup\ptlog.txt' -Value $lines -Encoding ASCII
'USER=' + $U + ' ' + (($lines) -join [char]124)
