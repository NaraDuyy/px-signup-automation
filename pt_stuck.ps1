$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
'--- tail idx17 ---'
(Get-Content 'C:\px-signup\pt20_17.out' -Tail 10) -join "`r`n"
'--- err ---'
(Get-Content 'C:\px-signup\pt20_17_err.out' -Tail 5 -ErrorAction SilentlyContinue) -join "`r`n"
(& $a connect $d) | Out-Null
'echo=' + ((& $a -s $d shell echo ok) -join ' ')
'fg=' + ((& $a -s $d shell "dumpsys activity activities | grep -m1 mResumedActivity") -join ' ')
'proxy=' + ((& $a -s $d shell settings get global http_proxy) -join ' ')
'--- host load ---'
'cpu=' + [math]::Round((Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average, 0)
'mem_free_gb=' + [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 1)
