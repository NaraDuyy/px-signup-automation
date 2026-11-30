# Daily disk maintenance for the CDP fleet.
# Profiles are now one per slot, but cache inside them still grows, and the
# runner logs (cdp_live.jsonl) grow without bound. This stops the fleet, wipes
# the profiles, trims logs, and restarts the fleet.
$ErrorActionPreference = "SilentlyContinue"
$log = "C:\px-signup\disk_clean.log"

function L($m) {
    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $m"
    Add-Content -Path $log -Value $line
}

$before = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
L "start free=${before}GB"

# 1. stop the fleet so profiles are not locked
& schtasks /end /tn px-cdp-live | Out-Null
Start-Sleep -Seconds 4
Get-Process msedgewebview2, python | Stop-Process -Force
Start-Sleep -Seconds 4

# 2. wipe every WebView2 profile (regenerated on next start, one per slot)
$dirs = @(Get-ChildItem $env:TEMP -Directory -Filter "wv2_live*")
foreach ($d in $dirs) { & cmd /c "rmdir /s /q ""$($d.FullName)""" | Out-Null }
L "removed_profiles=$($dirs.Count)"

# 3. temp files older than two days
$cut = (Get-Date).AddDays(-2)
Get-ChildItem $env:TEMP -Recurse -Force |
    Where-Object { $_.LastWriteTime -lt $cut } |
    Remove-Item -Recurse -Force
L "temp_pruned"

# 4. runner jsonl: keep the last 20k lines
$j = "C:\px-signup\cdp_live.jsonl"
if (Test-Path $j) {
    $n = @(Get-Content $j).Count
    if ($n -gt 20000) {
        Get-Content $j -Tail 20000 | Set-Content $j
        L "jsonl_trimmed from=$n"
    }
}

# 5. any single log over 50 MB: keep the tail
Get-ChildItem "C:\px-signup\*.log" |
    Where-Object { $_.Length -gt 50MB } |
    ForEach-Object {
        Get-Content $_.FullName -Tail 5000 | Set-Content $_.FullName
        L "trimmed=$($_.Name)"
    }

# 6. restart
& schtasks /run /tn px-cdp-live | Out-Null
$after = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
L "done free=${after}GB reclaimed=$([math]::Round($after - $before, 2))GB"
