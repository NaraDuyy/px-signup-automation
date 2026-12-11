"--- headless ---"
Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue | ForEach-Object {
    "pid=$($_.ProcessId) creation=$($_.CreationDate)"
    $cl = $_.CommandLine
    if ($cl) { $cl.Substring(0, [Math]::Min(240, $cl.Length)) }
}
"--- dnplayer ---"
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object {
    $cl = $_.CommandLine
    if ($cl) { "pid=$($_.ProcessId) " + $cl.Substring(0, [Math]::Min(200, $cl.Length)) }
}
"--- ld logs ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9' -Filter '*.log' -ErrorAction SilentlyContinue | Select-Object -Last 5 | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime }
