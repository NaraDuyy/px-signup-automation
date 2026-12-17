$ps = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin\.py' }
foreach ($p in $ps) { [string]$p.ProcessId + ' | ' + $p.CommandLine }
'count=' + @($ps).Count
$logs = @('autojoin.log')
foreach ($i in 1..19) { $logs += ('autojoin_w' + $i + '.log') }
foreach ($f in $logs) {
  $i = Get-Item ('C:\px-signup\' + $f) -ErrorAction SilentlyContinue
  if ($i) { $f + ' ' + $i.LastWriteTime.ToString('HH:mm:ss') + ' ' + $i.Length }
}
