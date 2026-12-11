"boxes=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
"ui=" + ((Get-Process dnplayer -ErrorAction SilentlyContinue | Measure-Object).Count)
"---- ports ----"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | Sort-Object LocalPort | ForEach-Object { $_.LocalPort }
"---- launch out ----"
if (Test-Path 'C:\px-signup\ldlaunch_all.out') { Get-Content 'C:\px-signup\ldlaunch_all.out' -Tail 12 }
"---- instances.txt ----"
Get-Content 'C:\px-signup\instances.txt'
"---- vbox per instance ----"
foreach ($n in 4..10) { "leidian${n} vbox=" + (Test-Path "C:\LDPlayer\LDPlayer9\vms\leidian$n\leidian.vbox") + " log=" + (Test-Path "C:\LDPlayer\LDPlayer9\vms\leidian$n\Logs\VBox.log") }
