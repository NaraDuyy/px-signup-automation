$ps = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin\.py' }
foreach ($p in $ps) { [string]$p.ProcessId + ' | ' + $p.CommandLine }
'count=' + @($ps).Count
foreach ($f in @('autojoin.log','autojoin_w1.log','autojoin_w2.log','autojoin_w3.log','autojoin_w4.log','autojoin_w5.log','autojoin_w6.log','autojoin_w7.log','autojoin_w8.log','autojoin_w9.log')) {
  $i = Get-Item ('C:\px-signup\' + $f) -ErrorAction SilentlyContinue
  if ($i) { $f + ' ' + $i.LastWriteTime.ToString('HH:mm:ss') + ' ' + $i.Length }
}
