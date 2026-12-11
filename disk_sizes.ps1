Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms' -Directory | Where-Object { $_.Name -like 'leidian*' } | ForEach-Object {
    $d = Join-Path $_.FullName 'data.vmdk'
    $s = Join-Path $_.FullName 'sdcard.vmdk'
    $ds = if (Test-Path $d) { (Get-Item $d).Length } else { -1 }
    $ss = if (Test-Path $s) { (Get-Item $s).Length } else { -1 }
    $sz = Join-Path $_.FullName 'system.vmdk'
    $szs = if (Test-Path $sz) { (Get-Item $sz).Length } else { -1 }
    $_.Name + ' data=' + $ds + ' sdcard=' + $ss + ' sys=' + $szs
}
"---- free space ----"
Get-PSDrive C | ForEach-Object { 'free_gb=' + [math]::Round($_.Free / 1GB, 1) }
