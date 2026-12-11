$l = 'C:\LDPlayer\LDPlayer9\vms\leidian1\Logs\VBox.log'
if (Test-Path $l) { (Get-Content $l -Tail 12) -join "`n" } else { "no vbox log" }
"---"
"lastwrite=" + ((Get-Item $l).LastWriteTime)
