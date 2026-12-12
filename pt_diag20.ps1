'now=' + (Get-Date -Format 'HH:mm:ss')
'box=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
'ps=' + ((Get-Process powershell -ErrorAction SilentlyContinue | Measure-Object).Count)
'py=' + ((Get-Process python -ErrorAction SilentlyContinue | Measure-Object).Count)
$os = Get-CimInstance Win32_OperatingSystem
'cpu_pct=' + [math]::Round((Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average, 1)
'ram_free_gb=' + [math]::Round($os.FreePhysicalMemory / 1MB, 1)
$files = Get-ChildItem 'C:\px-signup\pt20_*.out' | Sort-Object LastWriteTime
'newest_out=' + $files[-1].Name + ' ' + $files[-1].LastWriteTime.ToString('HH:mm:ss')
'oldest_out=' + $files[0].Name + ' ' + $files[0].LastWriteTime.ToString('HH:mm:ss')
'--- idx2 tail ---'
Get-Content 'C:\px-signup\pt20_2.out' -Tail 5
'--- idx23 tail ---'
Get-Content 'C:\px-signup\pt20_23.out' -Tail 5
