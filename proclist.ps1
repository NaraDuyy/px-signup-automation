$out = 'C:\px-signup\proclist.txt'
('proclist ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin|rot_one' } | ForEach-Object { ([string]$_.ProcessId + ' | ' + $_.CommandLine) | Out-File $out -Append -Encoding ascii }
'--- watchdog.log tail' | Out-File $out -Append -Encoding ascii
Get-Content 'C:\px-signup\watchdog.log' -Tail 6 -ErrorAction SilentlyContinue | Out-File $out -Append -Encoding ascii
'--- wd10 info' | Out-File $out -Append -Encoding ascii
(& schtasks /query /tn wd10 /fo list /v 2>&1) | Select-String 'Last Run Time|Next Run Time|Last Result|Status' | Out-File $out -Append -Encoding ascii
'--- startw10 info' | Out-File $out -Append -Encoding ascii
(& schtasks /query /tn startw10 /fo list /v 2>&1) | Select-String 'Last Run Time|Next Run Time|Last Result|Status' | Out-File $out -Append -Encoding ascii
