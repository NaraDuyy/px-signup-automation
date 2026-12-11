foreach ($i in 2, 5) {
    $p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    "--- cfg$i (first 300 chars) ---"
    (Get-Content $p -Raw).Substring(0, [Math]::Min(300, (Get-Content $p -Raw).Length))
    ""
}
