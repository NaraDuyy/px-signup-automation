$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
& $ld quit --index 11 2>&1 | Out-Null
Start-Sleep -Seconds 4
& $ld modify --index 11 --resolution 720,1280 --cpu 2 --memory 2048 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $ld rename --index 11 --rename rb4 2>&1 | Out-Null
$cfg = 'C:\LDPlayer\LDPlayer9\vms\config\leidian11.config'
$j = Get-Content $cfg -Raw
$j = $j -replace '"basicSettings\.adbDebug"\s*:\s*0', '"basicSettings.adbDebug": 1'
Set-Content $cfg -Value $j -Encoding UTF8
"adbDebug_line=" + ((Select-String -Path $cfg -Pattern 'adbDebug').Line -join ' ')
"vbox=" + (Test-Path 'C:\LDPlayer\LDPlayer9\vms\leidian11\leidian.vbox')
"row11=" + ((& $ld list2 | Select-String '^11,').Line)
Set-Content 'C:\px-signup\instances.txt' -Value '11' -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
"relaunch_11"
