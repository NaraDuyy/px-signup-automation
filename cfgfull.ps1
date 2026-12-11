foreach ($i in 2, 20) {
    "=== leidian$i.config ==="
    Get-Content "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config" -ErrorAction SilentlyContinue | ForEach-Object { $_.Trim() }
    ""
}
