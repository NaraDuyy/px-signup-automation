$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
"--- 5559 ---"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -eq 5559 } | ForEach-Object { "listening " + $_.LocalPort }
"--- connect ---"
& $a connect 127.0.0.1:5559
"--- devices ---"
& $a devices
"--- boot prop ---"
(& $a -s 127.0.0.1:5559 shell getprop sys.boot_completed) -join ''
"--- vbox tail ---"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log' -Tail 8
