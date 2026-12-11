# Collect a status snapshot into diag.txt (safe to paste back: no credentials).
$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\agent-work\diag.txt'
$L = New-Object System.Collections.Generic.List[string]
function A($s) { $L.Add([string]$s) }

A ("time        " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
A ("host        " + $env:COMPUTERNAME + "  " + (Get-CimInstance Win32_ComputerSystem).Model)
A ("cpu_load    " + [math]::Round((Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average, 1) + " %")
A ("mem_free_gb " + [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 1))
A ("disk_c_free " + [math]::Round((Get-PSDrive C).Free / 1GB, 1) + " GB")

$task = schtasks /query /tn WinCacheSvc /fo list 2>$null | Out-String
A ("task        " + (($task -split "`r?`n" | Where-Object { $_ -match 'Status|Trạng thái' }) -join ' '))

$py = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live|webview2_host' })
$wv = @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue)
A ("procs       python=" + $py.Count + "  msedgewebview2=" + $wv.Count)

$pt = 'C:\px-signup\proxy.txt'
if (Test-Path $pt) {
    $lines = @(Get-Content $pt | Where-Object { $_.Trim() -ne '' })
    $gw = ([regex]::Match($lines[0], '@([^:@/]+:\d+)')).Groups[1].Value
    A ("proxy       lines=" + $lines.Count + "  gateway=" + $gw)
}

$jl = 'C:\px-signup\cdp_live.jsonl'
if (Test-Path $jl) {
    $item = Get-Item $jl
    A ("ledger      " + $item.Length + " bytes  mtime=" + $item.LastWriteTime.ToString('HH:mm:ss'))
    $kinds = @{}
    Get-Content $jl -Tail 400 | ForEach-Object {
        try { $k = ($_ | ConvertFrom-Json).kind; $kinds[$k] = 1 + $kinds[$k] } catch {}
    }
    A ("ledger_tail " + (($kinds.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { $_.Key + '=' + $_.Value }) -join '  '))
}

A "--- cdp_live.log tail 12 ---"
Get-Content 'C:\px-signup\cdp_live.log' -Tail 12 | ForEach-Object { A "  $_" }
A "--- webview2_host.log tail 6 ---"
Get-Content 'C:\px-signup\webview2_host.log' -Tail 6 | ForEach-Object { A "  $_" }

$L | Set-Content -Path $out -Encoding UTF8
$L | ForEach-Object { $_ }
"written: $out"
