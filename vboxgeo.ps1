foreach ($i in 2, 20) {
    $v = "C:\LDPlayer\LDPlayer9\vms\leidian$i\leidian.vbox"
    if (Test-Path $v) {
        "--- idx$i vbox display ---"
        Select-String -Path $v -Pattern 'Display|width|height|VRDE' | Select-Object -First 6 | ForEach-Object { $_.Line.Trim() }
    } else { "idx$i vbox missing" }
}
"--- idx20 config raw ---"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian20.config' -Raw
