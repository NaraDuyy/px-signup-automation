$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
$out = 'C:\px-signup\ev.txt'
Remove-Item $out -ErrorAction SilentlyContinue
$p = Start-Process -FilePath $a -ArgumentList @('-s', $d, 'shell', 'timeout 6 getevent -lt /dev/input/event2') -RedirectStandardOutput $out -PassThru -NoNewWindow
Start-Sleep -Seconds 2
& $a -s $d shell input tap 360 229 | Out-Null
Wait-Process -Id $p.Id -Timeout 10
Start-Sleep -Seconds 1
"lines=" + ((Get-Content $out) | Measure-Object).Count
(Get-Content $out) | Select-Object -First 30 | ForEach-Object { "  " + $_ }
