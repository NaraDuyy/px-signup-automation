$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
foreach ($i in 2, 3, 29, 20) {
    $port = 5555 + (2 * $i)
    $d = "127.0.0.1:$port"
    & $adm connect $d 2>&1 | Out-Null
    $sz = ((& $adm -s $d shell wm size 2>&1) -join ' ').Trim()
    $dn = ((& $adm -s $d shell wm density 2>&1) -join ' ').Trim()
    "idx$i port=$port size=[$sz] density=[$dn]"
    $ov = ((& $adm -s $d shell wm size 2>&1) -join ' ')
    if ($ov -match 'Override') { "   effective=" + $ov }
}
"--- config resolution keys ---"
foreach ($i in 2, 3, 29, 20) {
    $p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    if (Test-Path $p) {
        $j = Get-Content $p -Raw
        $ms = [regex]::Matches($j, '"[A-Za-z]*[Rr]esolution[A-Za-z]*"\s*:\s*[^,}]+')
        $ds = [regex]::Matches($j, '"[A-Za-z]*[Dd]pi[A-Za-z]*"\s*:\s*[^,}]+')
        $ws = [regex]::Matches($j, '"(width|height)"\s*:\s*[^,}]+')
        "idx$i cfg: " + (($ms | ForEach-Object { $_.Value }) -join ' ; ') + " | " + (($ds | ForEach-Object { $_.Value }) -join ' ; ') + " | " + (($ws | ForEach-Object { $_.Value }) -join ' ; ')
    }
}
