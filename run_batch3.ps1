param([string]$Adb = '127.0.0.1:5559', [int]$Port = 18080, [string]$Sess = '1', [int]$Count = 15, [switch]$Rotate)
$log = "C:\px-signup\batch_$Port.log"
for ($k = 1; $k -le $Count; $k++) {
    $u = 'ldz' + (Get-Random -Minimum 1000000 -Maximum 9999999)
    $chars = (65..90) + (97..122) + (48..57)
    $p = 'Aa1!' + (-join (1..14 | ForEach-Object { [char]($chars | Get-Random) }))
    Add-Content $log ("$(Get-Date -Format 'HH:mm:ss') [$Port] start $k/$Count u=$u")
    & powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\ld_signup.ps1 -U $u -P $p -Sess $Sess -Adb $Adb -ProxyPort $Port -Rotate:$Rotate
    Add-Content $log ("$(Get-Date -Format 'HH:mm:ss') [$Port] done $k rc=$LASTEXITCODE")
    Start-Sleep -Seconds 8
}
Add-Content $log ("$(Get-Date -Format 'HH:mm:ss') [$Port] BATCH_COMPLETE")
