$ErrorActionPreference = 'SilentlyContinue'
Remove-Item 'C:\px-signup\STOP_LOOP' -Force -ErrorAction SilentlyContinue
if (-not (Test-Path 'C:\px-signup\farm_loop.csv')) {
    Set-Content 'C:\px-signup\farm_loop.csv' 'ts,slot,name,idx,status,user,exit_ip,note' -Encoding ASCII
}
foreach ($s in 1..5) {
    $tr = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File C:\px-signup\slot.ps1 -Slot ' + $s + ' -Minutes 150'
    (& schtasks /create /tn "slot$s" /tr $tr /sc once /st 00:00 /f /rl highest) | Out-Null
    (& schtasks /run /tn "slot$s") | Out-Null
    'started slot' + $s
}
