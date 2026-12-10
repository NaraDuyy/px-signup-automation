$ErrorActionPreference = 'SilentlyContinue'
$f = Get-Item 'C:\px-signup\stealth_driver.py'
"driver_mtime=" + $f.LastWriteTime.ToString('HH:mm:ss') + " size=" + $f.Length + " now=" + (Get-Date).ToString('HH:mm:ss')
"hlog_occurrences=" + ((Select-String -Path $f.FullName -Pattern '_hlog' -SimpleMatch).Count)
"--- newest drv logs mentioning the hold branch ---"
$m = Select-String -Path 'C:\px-signup\live_*_drv.log' -Pattern 'pressing it instead of dropping' -SimpleMatch
"branch_lines=" + $m.Count
$m | Select-Object -Last 2 | ForEach-Object { "  " + $_.Filename + ": " + $_.Line }
