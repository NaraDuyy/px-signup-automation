$f = 'C:\px-signup\pt_logcat.txt'
$lines = Get-Content $f
$idx = @()
for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '#498') { $idx += $i } }
'hits498=' + $idx.Count
foreach ($j in $idx) { $lines[$j].Trim() }
'--- http lines ---'
($lines | Where-Object { $_ -match 'DFLog::Http' } | Select-Object -Last 25) | ForEach-Object { $_.Trim().Substring(0, [Math]::Min(240, $_.Trim().Length)) }
