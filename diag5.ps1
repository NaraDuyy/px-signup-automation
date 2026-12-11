"--- leidian2 dir ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian2' -Force -ErrorAction SilentlyContinue | Select-Object -First 20 | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }
"--- vbox log mtime ---"
(Get-Item 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log' -ErrorAction SilentlyContinue).LastWriteTime
"--- recent temp logs ---"
Get-ChildItem $env:TEMP, 'C:\ProgramData', 'C:\Users\ADMIN\AppData\Roaming' -Recurse -Include '*.log', '*.txt' -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-20) -and $_.Length -lt 2MB } |
    Select-Object -First 12 | ForEach-Object { $_.FullName + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }
"--- dnplayer cmdline ---"
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.ProcessId) started=$($_.CreationDate.ToString('HH:mm:ss'))" }
