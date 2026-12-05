$xml = schtasks /query /tn WinCacheSvc /xml
($xml | Select-String -Pattern '<Command>|<Arguments>').Line
"--- python processes:"
Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
    ForEach-Object { "{0} {1}" -f $_.ProcessId, $_.CommandLine }
"--- cmd processes:"
Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" |
    ForEach-Object { "{0} {1}" -f $_.ProcessId, $_.CommandLine }
