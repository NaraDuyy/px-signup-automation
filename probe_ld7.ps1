$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
$cfg = "$ld\vms\config\leidian1.config"
& "$ld\ldconsole.exe" quit --name rb1 | Out-Null
Start-Sleep -Seconds 8
$j = Get-Content $cfg -Raw | ConvertFrom-Json
$j | Add-Member -NotePropertyName 'basicSettings.adbDebug' -NotePropertyValue 1 -Force
$j | Add-Member -NotePropertyName 'basicSettings.rootPermission' -NotePropertyValue $true -Force
$json = $j | ConvertTo-Json -Depth 6
[IO.File]::WriteAllText($cfg, $json, (New-Object System.Text.UTF8Encoding($false)))
"adbDebug now=" + ((Get-Content $cfg -Raw | ConvertFrom-Json).'basicSettings.adbDebug')
& "$ld\ldconsole.exe" launch --name rb1 | Out-Null
Start-Sleep -Seconds 50
"--- list2 ---"
& "$ld\ldconsole.exe" list2
"--- listening ---"
(netstat -ano | Select-String -Pattern ':55\d\d\s') | ForEach-Object { "  " + $_.Line.Trim() }
"--- adb ---"
& "$ld\adb.exe" kill-server | Out-Null
Start-Sleep -Seconds 1
& "$ld\adb.exe" connect 127.0.0.1:5557
& "$ld\adb.exe" devices
"--- ldconsole adb test ---"
$o = & "$ld\ldconsole.exe" adb --name rb1 --command "shell getprop ro.product.model" 2>&1
"  out=" + ($o -join ' | ')
