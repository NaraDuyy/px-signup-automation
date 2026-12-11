$cands = @(
    'C:\Users\ADMIN\.VirtualBox\VirtualBox.xml',
    'C:\Users\ADMIN\AppData\Roaming\VirtualBox\VirtualBox.xml',
    'C:\LDPlayer\LDPlayer9\.VirtualBox\VirtualBox.xml',
    'C:\LDPlayer\LDPlayer9\vms\VirtualBox.xml',
    'C:\ProgramData\VirtualBox\VirtualBox.xml'
)
foreach ($c in $cands) { if (Test-Path $c) { "FOUND $c ($([math]::Round((Get-Item $c).Length/1KB,1))KB)" } else { "no $c" } }
"--- search vms tree ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9' -Recurse -Filter 'VirtualBox*.xml' -ErrorAction SilentlyContinue -Depth 3 | ForEach-Object { "  $($_.FullName)" }
"--- Ld9BoxSVC env hint ---"
Get-CimInstance Win32_Process -Filter "Name='Ld9BoxSVC.exe'" -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.ProcessId) cmd=$($_.CommandLine)" }
