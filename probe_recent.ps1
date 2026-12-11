$ErrorActionPreference = 'SilentlyContinue'
$now = [int][double]::Parse((Get-Date -UFormat %s))
"now_epoch=$now  local=" + (Get-Date).ToString('HH:mm:ss')
"proxy_txt_mtime=" + (Get-Item 'C:\px-signup\proxy.txt').LastWriteTime.ToString('HH:mm:ss') +
  "  lines=" + (@(Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_.Trim() -ne '' }).Count)
"webview2_host.log mtime=" + (Get-Item 'C:\px-signup\webview2_host.log').LastWriteTime.ToString('HH:mm:ss')
$lines = Get-Content 'C:\px-signup\cdp_live.jsonl' -Tail 400
$recent = @()
foreach ($l in $lines) {
    try {
        $d = $l | ConvertFrom-Json
        if ($d.ts -and [double]$d.ts -gt ($now - 300)) { $recent += $d }
    } catch {}
}
"records_last_5min=" + $recent.Count
"--- sample ---"
$recent | Select-Object -Last 8 | ForEach-Object { "    " + $_.kind + "  ip=" + $_.ip + "  ts=" + ([datetime]'1970-01-01').AddSeconds([double]$_.ts).ToString('HH:mm:ss') }
"--- kinds last 5min ---"
$recent | Group-Object kind | ForEach-Object { "  " + $_.Name + " = " + $_.Count }
