foreach ($i in 2, 3) {
    $p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    $j = Get-Content $p -Raw
    "idx$i len=$($j.Length)"
    $ms = [regex]::Matches($j, '.{0,30}(?i)android.{0,60}')
    foreach ($m in $ms) { "  " + $m.Value }
}
