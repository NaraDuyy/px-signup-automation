"--- leidians.config ---"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidians.config' -Raw
"--- idx2.config ---"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -Raw
"--- idx20.config ---"
Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian20.config' -Raw
"--- system.vmdk locations ---"
@('C:\LDPlayer\LDPlayer9\system.vmdk', 'C:\LDPlayer\LDPlayer9\vms\system.vmdk') | ForEach-Object { if (Test-Path $_) { $f = Get-Item $_; "$($f.FullName) $($f.Length) $($f.LastWriteTime)" } else { "missing $_" } }
