$ErrorActionPreference = 'SilentlyContinue'
"--- rule ---"
netsh advfirewall firewall show rule name=agent-deny-hoang10 | Select-String 'Enabled|Direction|Action|RemoteIP|Profiles|Rule Name'
"--- profile state ---"
netsh advfirewall show allprofiles state | Select-String 'State|Profile'
"--- retest ---"
"retest_3389=" + (Test-NetConnection -ComputerName '100.115.116.16' -Port 3389 -InformationLevel Quiet -WarningAction SilentlyContinue)
"retest_22="   + (Test-NetConnection -ComputerName '100.115.116.16' -Port 22   -InformationLevel Quiet -WarningAction SilentlyContinue)
"retest_445="  + (Test-NetConnection -ComputerName '100.115.116.16' -Port 445  -InformationLevel Quiet -WarningAction SilentlyContinue)
