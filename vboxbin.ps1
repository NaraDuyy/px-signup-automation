$b = 'C:\Program Files\ldplayer9box'
if (Test-Path $b) {
    Get-ChildItem $b -Filter *.exe -ErrorAction SilentlyContinue | ForEach-Object { "  $($_.Name) $([math]::Round($_.Length/1MB,2))MB" }
} else { "no dir $b" }
"--- other candidate dirs ---"
foreach ($d in 'C:\LDPlayer\LDPlayer9', 'C:\Program Files\LDPlayer\LDPlayer9') {
    if (Test-Path $d) { Get-ChildItem $d -Filter *VBox* -ErrorAction SilentlyContinue | ForEach-Object { "  $d\$($_.Name)" } }
}
