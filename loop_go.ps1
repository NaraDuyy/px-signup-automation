$ErrorActionPreference = 'SilentlyContinue'
Remove-Item 'C:\px-signup\STOP_LOOP' -Force -ErrorAction SilentlyContinue
if (-not (Test-Path 'C:\px-signup\farm_loop.csv')) {
    Set-Content 'C:\px-signup\farm_loop.csv' 'ts,slot,name,idx,status,user,exit_ip,note' -Encoding ASCII
}
foreach ($s in 1..5) {
    $arg = "-NoProfile -ExecutionPolicy Bypass -File C:\px-signup\slot.ps1 -Slot $s -Minutes 150"
    Start-Process -FilePath 'powershell.exe' -ArgumentList $arg -WindowStyle Hidden | Out-Null
    Start-Sleep -Seconds 8
}
'loop_started'
