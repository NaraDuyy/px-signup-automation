param([string]$Adb = '127.0.0.1:5559', [int]$Port = 18080, [string]$Sess = '1', [int]$Count = 15, [switch]$Rotate, [int]$Idx = 2, [int]$ResetEvery = 4, [switch]$ResetFirst, [string]$Up = '')
$log = "C:\px-signup\batch_$Port.log"
for ($k = 1; $k -le $Count; $k++) {
    if (($k -eq 1 -and $ResetFirst) -or ($k -gt 1 -and (($k - 1) % $ResetEvery) -eq 0)) {
        Add-Content $log ("$(Get-Date -Format 'HH:mm:ss') [$Port] fingerprint_reset before $k")
        $rf = & powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\reset_fp.ps1 -Index $Idx 2>&1
        Add-Content $log ("$(Get-Date -Format 'HH:mm:ss') [$Port] " + (($rf -join ' ').Trim()))
        Start-Sleep -Seconds 10
    }
    $u = 'ldz' + (Get-Random -Minimum 1000000 -Maximum 9999999)
    $chars = (65..90) + (97..122) + (48..57)
    $p = 'Aa1!' + (-join (1..14 | ForEach-Object { [char]($chars | Get-Random) }))
    Add-Content $log ("$(Get-Date -Format 'HH:mm:ss') [$Port] start $k/$Count u=$u")
    $extra = @()
    if ($Rotate) { $extra += '-Rotate' }
    if ($Up -ne '') { $extra += @('-Up', $Up) }
    & powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\ld_signup.ps1 -U $u -P $p -Sess $Sess -Adb $Adb -ProxyPort $Port @extra
    Add-Content $log ("$(Get-Date -Format 'HH:mm:ss') [$Port] done $k rc=$LASTEXITCODE")
    Start-Sleep -Seconds 8
}
Add-Content $log ("$(Get-Date -Format 'HH:mm:ss') [$Port] BATCH_COMPLETE")
