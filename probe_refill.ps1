$ErrorActionPreference = 'SilentlyContinue'
"--- refill180.bat ---"
Get-Content 'C:\px-signup\refill180.bat' -TotalCount 15
"--- pool_refill.log tail ---"
Get-Content 'C:\px-signup\pool_refill.log' -Tail 20
"--- Proxy task ---"
schtasks /query /tn Proxy /xml 2>$null | Select-String -Pattern 'Command|Arguments'
"--- proxy.txt age ---"
$f = Get-Item 'C:\px-signup\proxy.txt'
"mtime=" + $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + " size=" + $f.Length
