$o='C:\px-signup\rotate_dev.txt'; $py='C:\Program Files\Python313\python.exe'
'go ' + (Get-Date -Format 'HH:mm:ss') | Out-File $o -Encoding ascii
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin' } | ForEach-Object { 'killed ' + $_.ProcessId | Out-File $o -Append -Encoding ascii; Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 1
(& $py C:\px-signup\rot_one.py 127.0.0.1:5557 2>&1) | Out-File $o -Append -Encoding ascii
(& $py C:\px-signup\rot_one.py 127.0.0.1:5561 2>&1) | Out-File $o -Append -Encoding ascii
(& 'C:\px-signup\spawn_watchers.ps1' 2>&1) | Out-File $o -Append -Encoding ascii
Start-Sleep -Seconds 8
$pyc = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin' }
('autojoin procs: ' + @($pyc).Count) | Out-File $o -Append -Encoding ascii
'done' | Out-File $o -Append -Encoding ascii
