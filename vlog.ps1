foreach ($i in 2, 20) {
    $lg = "C:\LDPlayer\LDPlayer9\vms\leidian$i\Logs\VBox.log"
    "--- idx$i ---"
    if (Test-Path $lg) {
        Select-String -Path $lg -Pattern '720x1280|1280x720|lcd|Display' | Select-Object -First 6 | ForEach-Object { $_.Line.Trim().Substring(0, [Math]::Min(140, $_.Line.Trim().Length)) }
    } else { "no log" }
}
