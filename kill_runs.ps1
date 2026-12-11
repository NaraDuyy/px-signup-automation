Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'run_committed|ld_signup' } | ForEach-Object {
    "kill=$($_.ProcessId) " + $_.CommandLine.Substring(0, [Math]::Min(70, $_.CommandLine.Length))
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'relay_aw' } | ForEach-Object {
    "kill_relay=$($_.ProcessId)"
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 3
"remaining=" + ((Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'run_committed|ld_signup' } | Measure-Object).Count)
"listen_18080=" + ((Get-NetTCPConnection -LocalPort 18080 -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count)
