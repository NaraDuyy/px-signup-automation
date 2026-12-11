$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- config valid ---"
try { $j = Get-Content "$ld\vms\config\leidian1.config" -Raw | ConvertFrom-Json; "json_ok adb=" + $j.'basicSettings.adbDebug' + " root=" + $j.'basicSettings.rootPermission' } catch { "json_err=" + $_.Exception.Message }
"--- recent ld logs ---"
$logs = Get-ChildItem 'C:\LDPlayer\LDPlayer9','C:\Users\ADMIN\AppData\Local\XuanZhi9' -Recurse -Include '*.log' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 3
$logs | ForEach-Object {
    "  FILE " + $_.FullName + " " + $_.LastWriteTime.ToString('HH:mm:ss')
    Get-Content $_.FullName -Tail 12 | ForEach-Object { "    " + $_ }
}
"--- relaunch ---"
& "$ld\ldconsole.exe" launch --name rb1 | Out-Null
foreach ($i in 1..6) {
    Start-Sleep -Seconds 10
    $l = (& "$ld\ldconsole.exe" list2) | Where-Object { $_ -match ',rb1,' }
    "  t+" + ($i*10) + "s  " + $l
}
