$out = 'C:\px-signup\state2.txt'
'' | Set-Content $out
function A($m) { Add-Content $out $m }
A ('boot=' + (Get-CimInstance Win32_OperatingSystem).LastBootUpTime + '  now=' + (Get-Date))
A ('disk_free_gb=' + [math]::Round((Get-PSDrive C).Free / 1GB, 1))
$vms = 'C:\LDPlayer\LDPlayer9\vms'
if (Test-Path $vms) {
    $d = Get-ChildItem $vms -Directory -ErrorAction SilentlyContinue
    A ('vms_dirs=' + $d.Count + ' -> ' + (($d | Select-Object -First 30 | ForEach-Object { $_.Name }) -join ','))
    foreach ($x in ($d | Select-Object -First 4)) {
        $cfg = Join-Path $x.FullName 'leidian.vbox'
        A ('  ' + $x.Name + ' vbox=' + (Test-Path $cfg) + ' lastwrite=' + $x.LastWriteTime.ToString('MM-dd HH:mm'))
    }
} else { A 'vms dir missing' }
A ('leidian configs in root: ' + (@(Get-ChildItem 'C:\LDPlayer\LDPlayer9\*.config' -ErrorAction SilentlyContinue)).Count)
A ('ldconsole mtime=' + ((Get-Item 'C:\LDPlayer\LDPlayer9\ldconsole.exe').LastWriteTime.ToString('MM-dd HH:mm')))
A '--- ldplayer log tail ---'
$lg = Get-ChildItem 'C:\LDPlayer\LDPlayer9\log' -Recurse -Filter '*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) {
    A ('log=' + $lg.FullName + ' ' + $lg.LastWriteTime.ToString('MM-dd HH:mm'))
    A (((Get-Content $lg.FullName -Tail 12 -ErrorAction SilentlyContinue)) -join "`r`n")
} else { A 'no log' }
(Get-Content $out -Raw)
