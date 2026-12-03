$bat = 'C:\px-signup\cdp_loop.bat'
'--- env in launcher ---'
Get-Content $bat | Where-Object { $_ -match '^\s*set ' } | ForEach-Object { $_.Trim() }
'--- tracebacks in log ---'
"traceback_count=" + @(Select-String -Path 'C:\px-signup\cdp_live.log' -Pattern 'Traceback' -ErrorAction SilentlyContinue).Count
"error_count=" + @(Select-String -Path 'C:\px-signup\cdp_live.log' -Pattern 'Error' -ErrorAction SilentlyContinue).Count
'--- hashes (8 chars) ---'
"driver=" + (Get-FileHash 'C:\px-signup\stealth_driver.py' -Algorithm SHA256).Hash.Substring(0,8)
"runner=" + (Get-FileHash 'C:\px-signup\run_cdp_live.py' -Algorithm SHA256).Hash.Substring(0,8)
'--- last 3 log lines ---'
Get-Content 'C:\px-signup\cdp_live.log' -Tail 3 | ForEach-Object { $_.Trim() }
