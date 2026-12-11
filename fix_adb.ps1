function Log($m) { Add-Content 'C:\px-signup\adb_fix.log' ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
for ($i = 0; $i -lt 40; $i++) { if (-not (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)) { break }; Start-Sleep -Seconds 3 }
Log ('boxes_stopped=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count))
foreach ($n in 4..10) {
    $p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$n.config"
    $j = Get-Content $p -Raw | ConvertFrom-Json
    $add = @{
        'basicSettings.adbDebug' = 1
        'basicSettings.rootPermission' = $true
        'basicSettings.rootMode' = $true
        'basicSettings.standaloneSysVmdk' = $false
        'basicSettings.isForstStart' = $false
        'statusSettings.closeOption' = 1
        'basicSettings.fsAutoSize' = 1
    }
    foreach ($k in $add.Keys) {
        $j | Add-Member -NotePropertyName $k -NotePropertyValue $add[$k] -Force
    }
    ($j | ConvertTo-Json -Depth 8) | Set-Content $p -Encoding UTF8
    $chk = (Get-Content $p -Raw | ConvertFrom-Json) | Select-Object -ExpandProperty 'basicSettings.adbDebug'
    Log "rb$n adbDebug=$chk"
}
Log 'ADBFIX_DONE'
