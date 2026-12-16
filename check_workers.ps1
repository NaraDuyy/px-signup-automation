$ps = Get-CimInstance Win32_Process -Filter "Name='python.exe'"
foreach ($p in $ps) { [string]$p.ProcessId + ' | ' + $p.CommandLine }
'count=' + @($ps).Count
foreach ($f in 'autojoin.log','autojoin_w1.log','autojoin_w2.log') {
  $i = Get-Item ('C:\px-signup\' + $f)
  $f + ' ' + $i.LastWriteTime.ToString('HH:mm:ss') + ' ' + $i.Length
}
