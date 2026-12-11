$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
& $ld modify --index 11 --resolution 720,1280 --cpu 2 --memory 2048 2>&1 | Out-Null
$cfg = 'C:\LDPlayer\LDPlayer9\vms\config\leidian11.config'
$j = Get-Content $cfg -Raw
if ($j -notmatch '"adbDebug"\s*:\s*1') {
    $j = $j -replace '("basicSettings"\s*:\s*\{)', '$1"adbDebug":1,'
    if ($j -notmatch '"adbDebug"') { $j = $j -replace '\{', '{"basicSettings":{"adbDebug":1},', 1 }
    Set-Content $cfg -Value $j -Encoding UTF8
}
"adbDebug=" + ((Select-String -Path $cfg -Pattern 'adbDebug').Line)
$name = (& $ld list2 | Select-String '^11,').Line
"idx11=$name"
Set-Content 'C:\px-signup\instances.txt' -Value ("2`r`n3`r`n11") -Encoding ASCII
"instances=" + ((Get-Content 'C:\px-signup\instances.txt') -join ',')
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
"task_started"
