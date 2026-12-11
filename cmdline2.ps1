Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue |
    Select-Object -First 2 |
    ForEach-Object { "PID $($_.ProcessId):`n$($_.CommandLine)`n" }
"--- LdVBoxSVC / dnplayer ---"
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match 'LdVBoxSVC|dnplayer|dnmultiplayer|LdVBoxHeadless' } |
    Select-Object -First 6 |
    ForEach-Object { "$($_.Name) PID $($_.ProcessId): $($_.CommandLine)" }
