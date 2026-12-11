Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
for ($i = 0; $i -lt 40; $i++) {
    if (-not (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Seconds 3
}
"boxes_after_stop=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian2\player_life' -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\LDPlayer\LDPlayer9\vms\leidian3\player_life' -Force -ErrorAction SilentlyContinue
$cmd = 'cmd.exe /c "C:\LDPlayer\LDPlayer9\dnplayer.exe index=3 > C:\px-signup\dn3_out.txt 2>&1"'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\LDPlayer\LDPlayer9' } | Out-Null
Start-Sleep -Seconds 80
"boxes_now=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | ForEach-Object { "port " + $_.LocalPort }
"leidian3_log=" + (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian3\Logs\VBox.log')
"--- dn3_out ---"
if (Test-Path 'C:\px-signup\dn3_out.txt') { Get-Content 'C:\px-signup\dn3_out.txt' -Tail 20 }
