# Pack every spool file older than 8s into ONE zip and delete the originals.
# Streaming thousands of 1.2 KB lines through PowerShell-over-SSH loses rows
# (wrapping/quoting), so the transfer is now a binary archive instead.
$ErrorActionPreference = "SilentlyContinue"
$sp = "C:\px-signup\out"
$cut = (Get-Date).AddSeconds(-8)
$files = @(Get-ChildItem $sp -Filter "*.txt" | Where-Object { $_.LastWriteTime -lt $cut })
if ($files.Count -eq 0) { "NONE"; exit 0 }

$stamp = (Get-Date).ToString("yyyyMMddHHmmss")
$zip = "C:\px-signup\spool_$stamp.zip"
Compress-Archive -Path ($files | ForEach-Object { $_.FullName }) -DestinationPath $zip -Force
if (-not (Test-Path $zip)) { "ZIPFAIL"; exit 1 }
$files | ForEach-Object { Remove-Item $_.FullName -Force }
"ZIP $zip $($files.Count)"
