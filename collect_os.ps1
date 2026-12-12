$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
$ok = 0; $px = 0; $fail = 0; $run = 0
foreach ($i in $slots) {
    $f = "C:\px-signup\pt20_$i.out"
    if (-not (Test-Path $f)) { "idx=$i NORUN"; continue }
    $t = (Get-Content $f -Raw)
    $ac = ([regex]::Match($t, 'after_continue=(\d+)')).Groups[1].Value
    $done = ([regex]::Match($t, 'DONE ok=(\w+)'))
    $pw = ([regex]::Match($t, 'pw_done=(\d+)')).Groups[1].Value
    $h = ([regex]::Match($t, 'harvest=(.+)')).Groups[1].Value
    if ($done.Success) {
        if ($done.Groups[1].Value -eq 'True') { $ok++ } else { $fail++ }
    } else { $run++ }
    "idx=$i ac=$ac pw=$pw done=$($done.Groups[1].Value) harv=$($h.Substring(0,[Math]::Min(40,$h.Length)))"
}
"TOTAL ok=$ok fail=$fail running=$run"
'--- daemon ---'
(Get-Content 'C:\px-signup\ld_inputd.log' -Tail 4 -ErrorAction SilentlyContinue) -join "`r`n"
