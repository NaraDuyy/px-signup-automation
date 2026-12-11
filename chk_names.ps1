foreach ($n in 4..6) {
    $m = (Get-Content "C:\LDPlayer\LDPlayer9\vms\config\leidian$n.config" -Raw | Select-String -Pattern '"statusSettings.playerName": "[^"]*"').Matches.Value
    "idx${n}: $m"
}
