# Drain the rented box: the driver spools ONE closed file per event, so this
# reads and deletes them — no truncation, hence no file-lock errors.
$ErrorActionPreference = "Continue"
$log = "C:\Users\ADMIN\Desktop\roblox-account-checker\rental_sync.log"
$repo = "C:\Users\ADMIN\Desktop\roblox-account-checker"
$key = "C:\Users\ADMIN\.ssh\dedicated_ed25519"
$host_ = "ADMIN@100.78.45.10"
$scp = "C:\Windows\System32\OpenSSH\scp.exe"
$ssh = "C:\Windows\System32\OpenSSH\ssh.exe"
$opt = @("-q", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=NUL",
         "-o", "ConnectTimeout=15", "-i", $key)

function L($m) { "$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss')) $m" | Add-Content -Path $log }

# print every pending spool line, then delete the file it came from
$raw = & $ssh @opt $host_ "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\drain.ps1"

$created = New-Object System.Collections.Generic.List[string]
$globalized = New-Object System.Collections.Generic.List[string]
$atLines = New-Object System.Collections.Generic.List[string]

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
            # the worker deletes the C file once it globalizes, so rebuild the
            # created.txt row from the G record: same account, rotated cookie
            $created.Add("$($p[1]):$($p[2]):$($p[3])")
            $globalized.Add("$($p[1]):$($p[2]):$($p[3])")
            $atLines.Add((@{ user = $p[1]; ts = [int][DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); src = "cdp-inline" } | ConvertTo-Json -Compress))
        }
    }
}

if ($created.Count -gt 0)     { Add-Content -Path (Join-Path $repo "created.txt") -Value $created }
if ($globalized.Count -gt 0)  { Add-Content -Path (Join-Path $repo "bypass_result.txt") -Value $globalized }
if ($atLines.Count -gt 0)     { Add-Content -Path (Join-Path $repo "bypass_at.jsonl") -Value $atLines }

# pull the utilisation log (timestamp,cpu,free_gb,python,edge)
$stmp = Join-Path $env:TEMP "sync_stats.csv"
& $scp @opt "${host_}:C:/px-signup/stats.csv" $stmp 2>$null
if ((Test-Path $stmp) -and (Get-Item $stmp).Length -gt 10) {
    Copy-Item $stmp (Join-Path $repo "stats_rental.csv") -Force
}

# keep the home-side import using the rental's fresh pool
$ptmp = Join-Path $env:TEMP "sync_proxy.txt"
& $scp @opt "${host_}:C:/px-signup/proxy.txt" $ptmp 2>$null
if ((Test-Path $ptmp) -and (Get-Item $ptmp).Length -gt 100) {
    Copy-Item $ptmp (Join-Path $repo "proxy.txt") -Force
}

L "created=$($created.Count) globalized=$($globalized.Count)"
