$ErrorActionPreference = 'SilentlyContinue'
$p = 'C:\px-signup\hold_events.log'
if (-not (Test-Path $p)) { "no hold_events.log yet"; exit }
$t = Get-Content $p
"lines=" + $t.Count
"accepted=" + (($t | Select-String -SimpleMatch 'ACCEPTED').Count)
"still_up=" + (($t | Select-String -SimpleMatch 'still_up').Count)
"rect_missing=" + (($t | Select-String -SimpleMatch 'rect_missing').Count)
"press_failed=" + (($t | Select-String -SimpleMatch 'press_failed').Count)
"--- last 20 ---"
$t | Select-Object -Last 20
