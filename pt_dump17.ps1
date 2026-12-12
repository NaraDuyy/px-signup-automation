$p = 'C:\LDPlayer\LDPlayer9\vms\config\leidian17.config'
$raw = Get-Content $p -Raw
'len=' + $raw.Length
'head:'
$raw.Substring(0, [Math]::Min(400, $raw.Length))
'idx_adb=' + $raw.IndexOf('adbDebug')
if ($raw.IndexOf('adbDebug') -ge 0) { $j = $raw.IndexOf('adbDebug'); $raw.Substring([Math]::Max(0, $j - 60), 140) }
