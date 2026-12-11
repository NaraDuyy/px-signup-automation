Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'master2\.ps1|run_batch4\.ps1|ld_signup\.ps1|reset_fp\.ps1' } | ForEach-Object {
    "kill=$($_.ProcessId)"
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 2
"left=" + ((Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'master2\.ps1|run_batch4\.ps1|ld_signup\.ps1' } | Measure-Object).Count)
