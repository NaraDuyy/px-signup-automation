# Hourly, non-disruptive disk maintenance for the CDP fleet.
# Does NOT touch the running fleet: no task stop, no profile wipe. Only removes
# things that are already stale or unbounded (logs, old temp files, dead profiles).
$ErrorActionPreference = "SilentlyContinue"
$log = "C:\px-signup\disk_clean_hourly.log"

function L($m) {
    Add-Content -Path $log -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $m"
}

$before = [math]::Round((Get-PSDrive C).Free / 1GB, 2)

# 1. temp files older than one day, never inside an active WebView2 profile
$cut = (Get-Date).AddDays(-1)
$pruned = 0
Get-ChildItem $env:TEMP -Recurse -Force |
    Where-Object { $_.LastWriteTime -lt $cut -and $_.FullName -notlike "*wv2_live*" } |
    ForEach-Object { Remove-Item $_.FullName -Recurse -Force; $pruned++ }

# 2. profiles whose slot is no longer used (stale = untouched for a day)
$stale = @(Get-ChildItem $env:TEMP -Directory -Filter "wv2_live*" |
           Where-Object { $_.LastWriteTime -lt $cut })
foreach ($d in $stale) { & cmd /c "rmdir /s /q ""$($d.FullName)""" | Out-Null }

# 3. runner jsonl: keep the last 20k lines
$j = "C:\px-signup\cdp_live.jsonl"
if (Test-Path $j) {
    $n = @(Get-Content $j).Count
    if ($n -gt 20000) {
        Get-Content $j -Tail 20000 | Set-Content $j
        L "jsonl_trimmed from=$n"
    }
}

# 4. single log over 50 MB: keep the tail
Get-ChildItem "C:\px-signup\*.log" |
    Where-Object { $_.Length -gt 50MB } |
    ForEach-Object {
        Get-Content $_.FullName -Tail 5000 | Set-Content $_.FullName
        L "trimmed=$($_.Name)"
    }

$after = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
L "hourly done free=${before}->${after}GB pruned=$pruned stale_profiles=$($stale.Count)"
