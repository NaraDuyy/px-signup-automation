Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 4
"player_life exists: " + (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian2\player_life')
Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian2\player_life' -Force -ErrorAction SilentlyContinue
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian2' -Filter '*.lock' -Force -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item $_.FullName -Force; "removed lock " + $_.Name }
$cmd = 'cmd.exe /c "C:\LDPlayer\LDPlayer9\dnplayer.exe index=2 > C:\px-signup\dn_out.txt 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\LDPlayer\LDPlayer9' }
"spawn=" + $r.ReturnValue
Start-Sleep -Seconds 45
"box=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
"--- dn_out ---"
if (Test-Path 'C:\px-signup\dn_out.txt') { Get-Content 'C:\px-signup\dn_out.txt' -Tail 30 }
