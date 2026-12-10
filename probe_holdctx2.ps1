$ErrorActionPreference = 'SilentlyContinue'
$m = Select-String -Path 'C:\px-signup\cdp_live.log' -Pattern 'px_hold' -SimpleMatch -Context 1,3
"matches=" + $m.Count
$m | Select-Object -Last 2 | ForEach-Object {
    "--- match at line " + $_.LineNumber + " ---"
    $_.Context.PreContext + $_.Line + $_.Context.PostContext
}
