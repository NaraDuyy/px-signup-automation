$adb = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $adb connect 127.0.0.1:5561 2>&1 | Out-Null
Start-Sleep -Seconds 2
"rb3_boot=" + ((& $adb -s 127.0.0.1:5561 shell getprop sys.boot_completed 2>&1) -join '').Trim()
"rb2_boot=" + ((& $adb -s 127.0.0.1:5559 shell getprop sys.boot_completed 2>&1) -join '').Trim()
"boxes=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
"listening=" + (((Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | Select-Object -ExpandProperty LocalPort) -join ','))
