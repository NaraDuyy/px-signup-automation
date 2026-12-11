$root = 'C:\LDPlayer\LDPlayer9'
foreach ($i in 2, 3, 20, 31) {
    "=== idx $i ==="
    $d = Join-Path $root "vms\leidian$i"
    Get-ChildItem $d -Filter *.vmdk -ErrorAction SilentlyContinue | ForEach-Object { "  $($_.Name) $([math]::Round($_.Length/1MB,1))MB" }
    $vbox = Join-Path $d 'leidian.vbox'
    if (Test-Path $vbox) {
        Select-String -Path $vbox -Pattern 'HardDisk|StorageController|AttachedDevice|image uuid|location=' -ErrorAction SilentlyContinue |
            ForEach-Object { "  vbox: " + $_.Line.Trim() }
    }
}
"=== global images ==="
Get-ChildItem $root -Filter *.vmdk -ErrorAction SilentlyContinue | ForEach-Object { "  ROOT $($_.Name) $([math]::Round($_.Length/1MB,1))MB" }
if (Test-Path "$root\vms") { Get-ChildItem "$root\vms" -Filter *.vmdk -ErrorAction SilentlyContinue | ForEach-Object { "  VMS $($_.Name) $([math]::Round($_.Length/1MB,1))MB" } }
