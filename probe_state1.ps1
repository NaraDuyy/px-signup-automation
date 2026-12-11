$ErrorActionPreference = 'SilentlyContinue'
"--- listeners 55xx ---"
(netstat -ano | Select-String ':55[0-9][0-9]') | Select-Object -First 5 | ForEach-Object { "  " + $_.Line.Trim() }
"--- procs ---"
Get-Process Ld9BoxHeadless,dnplayer,dnconsole,LdVBoxHeadless -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.ProcessName + " pid=" + $_.Id }
"--- ld services ---"
Get-Service | Where-Object { $_.Name -match 'Ld|Leidian|XuanZhi|VBox' } | ForEach-Object { "  " + $_.Name + " " + $_.Status }
"--- ldplayer log tail ---"
$lg = Get-ChildItem 'C:\LDPlayer\LDPlayer9\*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "  file=" + $lg.Name; Get-Content $lg.FullName -Tail 6 | ForEach-Object { "    " + $_ } }
