Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'watch_extra' } | ForEach-Object {
    "kill_watch=$($_.ProcessId)"
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
"b1_ok=" + ((Select-String -Path 'C:\px-signup\batch_18080.log' -Pattern 'rc=0' | Measure-Object).Count)
"b1_fail=" + ((Select-String -Path 'C:\px-signup\batch_18080.log' -Pattern 'rc=3' | Measure-Object).Count)
"b2_ok=" + ((Select-String -Path 'C:\px-signup\batch_18081.log' -Pattern 'rc=0' | Measure-Object).Count)
"b2_fail=" + ((Select-String -Path 'C:\px-signup\batch_18081.log' -Pattern 'rc=3' | Measure-Object).Count)
