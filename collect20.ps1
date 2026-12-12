$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
$ok = 0; $fail = 0; $out = @()
foreach ($i in $slots) {
    $f = "C:\px-signup\pt20_$i.out"
    if (-not (Test-Path $f)) { $out += ('idx=' + $i + ' NOOUT'); continue }
    $t = Get-Content $f -Raw -ErrorAction SilentlyContinue
    $state = 'RUNNING'
    if ($t -match 'harvest=cookie_ok') { $state = 'COOKIE'; $ok++ }
    elseif ($t -match 'signup_ok=False|attempt_failed|RELAY_DEAD|STUCK_|PX_HOLD_BLOCKED|LANDSCAPE_ADB') { $state = 'FAIL'; $fail++ }
    elseif ($t -match 'signup_ok=True') { $state = 'SIGNUP_OK'; $ok++ }
    $ex = ''
    $m = [regex]::Match($t, 'exit=(\d+\.\d+\.\d+\.\d+)')
    if ($m.Success) { $ex = $m.Groups[1].Value }
    $last = (($t -split "`r?`n") | Where-Object { $_ -match '\S' } | Select-Object -Last 1)
    $out += ('idx=' + $i + ' ' + $state + ' exit=' + $ex + ' | ' + $last.Trim())
}
Add-Content 'C:\px-signup\pt20_spawn.txt' -Value '--- status ---' -Encoding ASCII
Add-Content 'C:\px-signup\pt20_spawn.txt' -Value ($out -join "`r`n") -Encoding ASCII
'okish=' + $ok + ' fail=' + $fail
$out
