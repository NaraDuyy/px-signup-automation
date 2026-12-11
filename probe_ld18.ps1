$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- services ---"
Get-Service | Where-Object { $_.Name -match 'LD|XuanZhi|VBox|Leidian' -or $_.DisplayName -match 'LDPlayer|XuanZhi|VirtualBox' } | ForEach-Object { "  " + $_.Name + " | " + $_.DisplayName + " | " + $_.Status }
"--- processes ---"
Get-Process | Where-Object { $_.ProcessName -match 'dn|Ld|VBox|leidian' } | ForEach-Object { "  " + $_.ProcessName + " " + $_.Id + " sess=" + $_.SessionId }
"--- try start service ---"
foreach ($s in (Get-Service | Where-Object { $_.Name -match '^Ld|XuanZhi|VBox' }).Name) {
    $st = (Get-Service $s).Status
    if ($st -ne 'Running') { $r = Start-Service $s -ErrorAction SilentlyContinue; "  start $s -> " + ((Get-Service $s).Status) }
}
"--- launch direct (foreground, capture) ---"
$o = & "$ld\ldconsole.exe" launch --name rb2 2>&1
"launch_out=" + ($o -join ' | ')
Start-Sleep -Seconds 45
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
Get-Process dnplayer -ErrorAction SilentlyContinue | ForEach-Object { "  dnplayer " + $_.Id + " sess=" + $_.SessionId }
