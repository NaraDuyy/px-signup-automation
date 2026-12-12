foreach ($i in @(19,24,25,26)) {
    "=== idx=$i ==="
    (Get-Content "C:\px-signup\pt20_$i.out" -Tail 6 -ErrorAction SilentlyContinue) -join "`r`n"
}
'ps_drivers=' + (@(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*ld_signup_os*' })).Count
'daemon_alive=' + (@(Get-Process python -ErrorAction SilentlyContinue | Where-Object { $_.Id -eq 19488 })).Count
