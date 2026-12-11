$e = $null
[void][System.Management.Automation.PSParser]::Tokenize((Get-Content 'C:\px-signup\ld_signup_pt.ps1' -Raw), [ref]$e)
if ($e.Count) { ($e | ForEach-Object { $_.Message + ' @line ' + $_.Token.StartLine }) -join ' | ' } else { 'PARSE_OK' }
'LOGTAIL= ' + ((Get-Content 'C:\px-signup\ld_signup.log' -Tail 4) -join ' / ')
'LAST= ' + ((Get-Content 'C:\px-signup\pt_last.txt') -join '')
