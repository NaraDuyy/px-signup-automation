$ErrorActionPreference = 'SilentlyContinue'
$drv = Get-ChildItem 'C:\px-signup\live_*_drv.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"newest=" + $drv.Name + " mtime=" + $drv.LastWriteTime.ToString('HH:mm:ss') + " size=" + $drv.Length
"--- tail ---"
Get-Content $drv.FullName -Tail 14 | ForEach-Object { $_ -replace '://[^@\s]+@', '://***@' }
$h = 'C:\px-signup\' + ($drv.Name -replace '_drv\.log$', '_host.log')
"--- host log tail (" + $h + ") ---"
Get-Content $h -Tail 8
