Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" | ForEach-Object {
    $cl = $_.CommandLine
    if ($cl -match 'leidian(2|3|20)\b') { "$($_.ProcessId) :: $cl" }
}
"--- px_cycle.vbs ---"
Get-Content 'C:\px-signup\px_cycle.vbs' -ErrorAction SilentlyContinue
