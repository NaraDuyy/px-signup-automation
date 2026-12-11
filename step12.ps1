$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell logcat -d -t 1500) | Out-File -Encoding utf8 C:\px-signup\lc3.txt
"---- 403/401/challenge ----"
Select-String -Path C:\px-signup\lc3.txt -Pattern '403', '401', 'hallenge', 'csrf', 'denied', 'WebView', 'chromium' | Select-Object -Last 12 | ForEach-Object { $_.Line }
"---- rbx errors ----"
Select-String -Path C:\px-signup\lc3.txt -Pattern 'rbx.' | Select-Object -Last 10 | ForEach-Object { $_.Line }
