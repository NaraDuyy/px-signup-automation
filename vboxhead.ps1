foreach ($i in 2, 20) {
    "=== idx$i vbox ==="
    Get-Content "C:\LDPlayer\LDPlayer9\vms\leidian$i\leidian.vbox" | Select-Object -First 35 | ForEach-Object { $_.TrimEnd() }
}
