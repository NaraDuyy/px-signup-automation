"==== leidian3.config (WORKS) ===="
Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian3.config' -Raw
"==== leidian4.config (HANGS) ===="
Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian4.config' -Raw
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 8
"---- restore fleet to 2,3 ----"
Set-Content 'C:\px-signup\instances.txt' "2`r`n3"
& 'C:\LDPlayer\LDPlayer9\ldconsole.exe' list2
