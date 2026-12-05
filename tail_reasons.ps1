$logs = Get-ChildItem 'C:\px-signup\live_*_drv.log' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 6
foreach ($f in $logs) {
    "=== " + $f.Name + "  (age " + [int]((Get-Date) - $f.LastWriteTime).TotalSeconds + "s)"
    Get-Content $f.FullName -Tail 6 | ForEach-Object { "   " + $_.Trim() }
}
"=== reason tally across the 40 newest logs:"
$pat = @{
  'form did not render' = 'form did not render'
  'px hold challenge up' = 'px hold challenge up'
  'deadline'            = 'deadline'
  'no answer'           = 'no answer'
  'ACCOUNT CREATED'     = 'ACCOUNT CREATED'
  'ERR_PROXY'           = 'ERR_PROXY'
  'CDP DEAD'            = 'CDP DEAD'
  'refusal'             = 'refusal'
}
$all = Get-ChildItem 'C:\px-signup\live_*_drv.log' | Sort-Object LastWriteTime -Descending |
       Select-Object -First 40
foreach ($k in $pat.Keys) {
    $n = ($all | Select-String -Pattern $pat[$k] -SimpleMatch | Measure-Object).Count
    "{0,-22} {1}" -f $k, $n
}
