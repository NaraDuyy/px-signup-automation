$p = Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue
"count=" + @($p).Count
$p | Sort-Object CreationDate | Select-Object -First 4 | ForEach-Object {
    "{0} | {1} | {2}" -f $_.ProcessId, $_.CreationDate.ToString("HH:mm"), $_.CommandLine
}
