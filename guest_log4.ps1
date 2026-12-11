$p = 'C:\LDPlayer\LDPlayer9\vms\leidian4\Logs\VBox.log'
"size_mb=" + [math]::Round((Get-Item $p).Length / 1MB, 2)
Get-Content $p | Select-String -Pattern 'Guest Log|PANIC|EXT4|ext4|fsck|mount|error|Error|abort' | Select-Object -Last 25 | ForEach-Object { $_.Line }
