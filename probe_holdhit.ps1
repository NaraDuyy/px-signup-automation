$ErrorActionPreference = 'SilentlyContinue'
$hit = Select-String -Path 'C:\px-signup\live_*_drv.log' -Pattern 'px hold challenge up' -SimpleMatch
if (-not $hit) { "no px_hold driver log found"; exit }
$f = $hit | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"file=" + $f.Filename + " at " + $f.LineNumber
"--- 30 lines from the hold onwards ---"
$lines = Get-Content $f.Path
$start = [Math]::Max(0, $f.LineNumber - 3)
$lines[$start..([Math]::Min($lines.Count - 1, $f.LineNumber + 26))] |
    ForEach-Object { $_ -replace '://[^@\s]+@', '://***@' }
