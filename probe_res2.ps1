$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
Stop-Process -Id 68228 -Force
Start-Sleep -Seconds 8
"5559_after_kill=" + ((netstat -ano | Select-String ':5559' | Select-String 'LISTENING') | Measure-Object).Count
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
foreach ($i in 1..8) {
    Start-Sleep -Seconds 12
    $l = (& "$ld\ldconsole.exe" list2) | Where-Object { $_ -match ',rb2,' } | Select-Object -First 1
    "  t+" + ($i*12) + " " + $l
    if (($l -split ',')[4] -ne '0') { break }
}
"--- ports ---"
(netstat -ano | Select-String -Pattern ':(5555|5557|5559|5565)\s' | Select-String 'LISTENING') | ForEach-Object { "  " + $_.Line.Trim() }
"--- ldlaunch2 ---"
Get-Content 'C:\px-signup\ldlaunch2.out' -ErrorAction SilentlyContinue
