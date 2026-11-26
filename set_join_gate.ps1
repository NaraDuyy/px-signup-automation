$ErrorActionPreference = 'Stop'
$dir = 'C:\px-signup'

# 1) bridge carrying the join gate
if (Test-Path "$dir\zerofarm_bridge.py.new") {
    Copy-Item "$dir\zerofarm_bridge.py" "$dir\zerofarm_bridge.py.bak_joingate" -Force
    Move-Item "$dir\zerofarm_bridge.py.new" "$dir\zerofarm_bridge.py" -Force
}

# 2) .env flag
$envf = "$dir\.env"
if (Test-Path $envf) {
    Copy-Item $envf "$envf.bak_joingate" -Force
    $l = Get-Content $envf | Where-Object { $_ -notmatch '^ZEROFARM_REQUIRE_JOIN=' }
    $l += 'ZEROFARM_REQUIRE_JOIN=1'
    Set-Content $envf $l -Encoding ascii
}

# 3) launchers must export it (.env is not auto-loaded)
foreach ($f in @('run_cycle.bat', 'imp.bat')) {
    $p = Join-Path $dir $f
    if (-not (Test-Path $p)) { continue }
    $t = Get-Content $p -Raw
    if ($t -match 'ZEROFARM_REQUIRE_JOIN') { continue }
    Copy-Item $p "$p.bak_joingate" -Force
    if ($t -match '(?m)^set ZEROFARM_REQUIRE_BYPASS=') {
        $t = [regex]::Replace($t, '(?m)^(set ZEROFARM_REQUIRE_BYPASS=.*)$', "`$1`r`nset ZEROFARM_REQUIRE_JOIN=1")
    } else {
        $t = "set ZEROFARM_REQUIRE_JOIN=1`r`n" + $t
    }
    Set-Content $p $t -NoNewline
}

# 4) verified-account list
if (Test-Path "$dir\join_pass.txt.new") {
    Move-Item "$dir\join_pass.txt.new" "$dir\join_pass.txt" -Force
}

"join gate installed: bridge=$((Test-Path "$dir\zerofarm_bridge.py")) pass=$((Test-Path "$dir\join_pass.txt"))"
