Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'master2\.ps1|run_batch4\.ps1|ld_signup\.ps1|reset_fp\.ps1' } | ForEach-Object {
    "kill=$($_.ProcessId)"
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 3
& powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\revfp.ps1 -Index 2 -Imei '358022026939597' -Mac '00DB078A0B9A' 2>&1 | ForEach-Object { $_ }
& powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\revfp.ps1 -Index 3 -Imei '358022029332634' -Mac '00DB8F5DC507' 2>&1 | ForEach-Object { $_ }
