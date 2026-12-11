"--- fleet procs ---"
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'fleet\.ps1' } | ForEach-Object { "pid=$($_.ProcessId) start=$($_.CreationDate) cmd=$($_.CommandLine.Substring(0,[Math]::Min(110,$_.CommandLine.Length)))" }
"--- fleet.out ---"
$fi = Get-Item 'C:\px-signup\fleet.out' -ErrorAction SilentlyContinue
if ($fi) { "len=$($fi.Length) mtime=$($fi.LastWriteTime)" }
Get-Content 'C:\px-signup\fleet.out' -Tail 6
"--- now ---"
(Get-Date).ToString('HH:mm:ss')
