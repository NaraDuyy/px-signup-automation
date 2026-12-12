$p = 'C:\LDPlayer\LDPlayer9\vms\config\leidian17.config'
$b = [System.IO.File]::ReadAllBytes($p)
'bytes=' + $b.Length
'first40=' + (($b[0..39] | ForEach-Object { $_.ToString('x2') }) -join ' ')
$t = [System.IO.File]::ReadAllText($p)
'--- text head ---'
$t.Substring(0, [Math]::Min(300, $t.Length))
'--- try parse ---'
try { $j = $t | ConvertFrom-Json; 'parsed=ok props=' + ($j.PSObject.Properties.Count) } catch { 'parse_fail: ' + $_.Exception.Message }
