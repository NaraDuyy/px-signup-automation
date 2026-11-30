# Drain both hosts via a zip handoff: ask the box to pack its spool, copy the
# archive, extend the master files, then delete the archive on the box.
# Replaces the SSH line-streaming, which was losing ~1/3 of the rows.
$ErrorActionPreference = "Continue"
$log = "C:\Users\ADMIN\Desktop\roblox-account-checker\rental_sync.log"
$repo = "C:\Users\ADMIN\Desktop\roblox-account-checker"
$key = "C:\Users\ADMIN\.ssh\dedicated_ed25519"
$hosts = @("100.78.45.10", "100.115.116.16")
$scp = "C:\Windows\System32\OpenSSH\scp.exe"
$ssh = "C:\Windows\System32\OpenSSH\ssh.exe"
$opt = @("-q", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=NUL",
         "-o", "ConnectTimeout=15", "-o", "ServerAliveInterval=10",
         "-o", "ServerAliveCountMax=2", "-o", "ConnectionAttempts=2", "-i", $key)

# A single hung ssh/scp used to leave this task in "Running" forever, and
# schtasks then refuses to start a new instance -- the drain stopped silently
# for the rest of the evening. Kill any earlier instance before working.
$self = $PID
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.CommandLine -like "*rental_sync_zip*" -and $_.ProcessId -ne $self } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

function L($m) { "$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss')) $m" | Add-Content -Path $log }

$created = New-Object System.Collections.Generic.List[string]
$globalized = New-Object System.Collections.Generic.List[string]
$atLines = New-Object System.Collections.Generic.List[string]
$pulled = 0
$filesSeen = 0

foreach ($h in $hosts) {
    $res = & $ssh @opt "ADMIN@$h" "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\drain_zip.ps1" 2>$null
    $line = (@($res) | Where-Object { $_ -like "ZIP *" } | Select-Object -First 1)
    if (-not $line) { continue }
    $parts = $line.Trim().Split(" ")
    if ($parts.Count -lt 3) { continue }
    $remoteZip = $parts[1]
    if ($parts.Count -ge 3) { $filesSeen += [int]$parts[2] }

    $localZip = Join-Path $env:TEMP ([IO.Path]::GetFileName($remoteZip))
    & $scp @opt "ADMIN@${h}:$($remoteZip -replace '\\', '/')" $localZip 2>$null
    if (-not (Test-Path $localZip)) { continue }

    $ex = Join-Path $env:TEMP ("unz_" + [IO.Path]::GetFileNameWithoutExtension($localZip))
    if (Test-Path $ex) { Remove-Item $ex -Recurse -Force }
    Expand-Archive -Path $localZip -DestinationPath $ex -Force

    foreach ($f in Get-ChildItem $ex -Filter "*.txt") {
        foreach ($ln in (Get-Content $f.FullName)) {
            $ln = "$ln".Trim()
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
            $pulled++
        }
    }

    Remove-Item $localZip -Force -ErrorAction SilentlyContinue
    Remove-Item $ex -Recurse -Force -ErrorAction SilentlyContinue
    & $ssh @opt "ADMIN@$h" "del /q `"$remoteZip`"" 2>$null

    $ptmp = Join-Path $env:TEMP ("sync_proxy_" + ($h -replace '\.', '_') + ".txt")
    & $scp @opt "ADMIN@${h}:C:/px-signup/proxy.txt" $ptmp 2>$null
    if ((Test-Path $ptmp) -and (Get-Item $ptmp).Length -gt 100) {
        Copy-Item $ptmp (Join-Path $repo "proxy.txt") -Force
    }
    $stmp = Join-Path $env:TEMP ("sync_stats_" + ($h -replace '\.', '_') + ".csv")
    & $scp @opt "ADMIN@${h}:C:/px-signup/stats.csv" $stmp 2>$null
    if ((Test-Path $stmp) -and (Get-Item $stmp).Length -gt 10) {
        Copy-Item $stmp (Join-Path $repo ("stats_" + ($h -replace '\.', '_') + ".csv")) -Force
    }
}

if ($created.Count -gt 0)    { Add-Content -Path (Join-Path $repo "created.txt") -Value $created }
if ($globalized.Count -gt 0) { Add-Content -Path (Join-Path $repo "bypass_result.txt") -Value $globalized }
if ($atLines.Count -gt 0)    { Add-Content -Path (Join-Path $repo "bypass_at.jsonl") -Value $atLines }

L "zip transfer files=$filesSeen rows=$pulled created=$($created.Count) globalized=$($globalized.Count)"
