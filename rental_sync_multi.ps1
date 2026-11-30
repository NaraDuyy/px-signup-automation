# Drain BOTH rented hosts into the same master files, and pull each one's pool.
# Same rules as the single-host version: read closed spool files over SSH, never
# truncate a file a writer holds, rebuild created.txt rows from the G record.
$ErrorActionPreference = "Continue"
$log = "C:\Users\ADMIN\Desktop\roblox-account-checker\rental_sync.log"
$repo = "C:\Users\ADMIN\Desktop\roblox-account-checker"
$key = "C:\Users\ADMIN\.ssh\dedicated_ed25519"
$hosts = @("100.78.45.10", "100.115.116.16")
$scp = "C:\Windows\System32\OpenSSH\scp.exe"
$ssh = "C:\Windows\System32\OpenSSH\ssh.exe"
$opt = @("-q", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=NUL",
         "-o", "ConnectTimeout=15", "-i", $key)

function L($m) { "$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss')) $m" | Add-Content -Path $log }

$created = New-Object System.Collections.Generic.List[string]
$globalized = New-Object System.Collections.Generic.List[string]
$atLines = New-Object System.Collections.Generic.List[string]

foreach ($h in $hosts) {
    $raw = & $ssh @opt "ADMIN@$h" "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\drain.ps1" 2>$null
    foreach ($ln in @($raw)) {
        if (-not $ln) { continue }
        $ln = $ln.Trim()
        if ($ln.StartsWith("C|")) {
            $p = $ln -split '\|', 4
            if ($p.Count -ge 4) { $created.Add("$($p[1]):$($p[2]):$($p[3])") }
        }
        elseif ($ln.StartsWith("G|")) {
            $p = $ln -split '\|', 4
            if ($p.Count -ge 4) {
                $created.Add("$($p[1]):$($p[2]):$($p[3])")
                $globalized.Add("$($p[1]):$($p[2]):$($p[3])")
                $atLines.Add((@{ user = $p[1]; ts = [int][DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); src = "cdp-inline" } | ConvertTo-Json -Compress))
            }
        }
    }
    # keep a copy of the freshest pool this host has
    $ptmp = Join-Path $env:TEMP ("sync_proxy_" + ($h -replace '\.', '_') + ".txt")
    & $scp @opt "ADMIN@${h}:C:/px-signup/proxy.txt" $ptmp 2>$null
    if ((Test-Path $ptmp) -and (Get-Item $ptmp).Length -gt 100) {
        Copy-Item $ptmp (Join-Path $repo "proxy.txt") -Force
    }
    # utilisation log, per host
    $stmp = Join-Path $env:TEMP ("sync_stats_" + ($h -replace '\.', '_') + ".csv")
    & $scp @opt "ADMIN@${h}:C:/px-signup/stats.csv" $stmp 2>$null
    if ((Test-Path $stmp) -and (Get-Item $stmp).Length -gt 10) {
        Copy-Item $stmp (Join-Path $repo ("stats_" + ($h -replace '\.', '_') + ".csv")) -Force
    }
}

if ($created.Count -gt 0)    { Add-Content -Path (Join-Path $repo "created.txt") -Value $created }
if ($globalized.Count -gt 0) { Add-Content -Path (Join-Path $repo "bypass_result.txt") -Value $globalized }
if ($atLines.Count -gt 0)    { Add-Content -Path (Join-Path $repo "bypass_at.jsonl") -Value $atLines }

L "created=$($created.Count) globalized=$($globalized.Count) hosts=$($hosts.Count)"
