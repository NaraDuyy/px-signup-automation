$adb = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($p in 5559, 5561, 5567) { & $adb connect "127.0.0.1:$p" 2>&1 | Out-Null }
Start-Sleep -Seconds 2
"devices=" + (((& $adb devices) -join ' ') -replace '\s+', ' ')
"boxes=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
foreach ($p in 5559, 5561, 5567) {
    $b = ((& $adb -s "127.0.0.1:$p" shell getprop sys.boot_completed 2>&1) -join '').Trim()
    "boot_$p=$b"
}
"cfg5_exists=" + (Test-Path 'C:\LDPlayer\LDPlayer9\vms\config\leidian5.config')
"cfg5_files=" + (((Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\config' -Filter 'leidian5*' -ErrorAction SilentlyContinue).Name) -join ',')
"adb5=" + ((Select-String -Path 'C:\LDPlayer\LDPlayer9\vms\config\leidian5.config' -Pattern 'adbDebug' -ErrorAction SilentlyContinue).Line -join ' ')
