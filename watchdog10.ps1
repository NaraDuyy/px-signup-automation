$n = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin\.py' }).Count
$ts = Get-Date -Format 'dd HH:mm'
if ($n -eq 0) {
  schtasks /run /tn startw10 | Out-Null
  ($ts + ' count=0 -> restarted startw10') | Out-File C:\px-signup\watchdog.log -Append -Encoding ascii
} else {
  ($ts + ' count=' + $n) | Out-File C:\px-signup\watchdog.log -Append -Encoding ascii
}
