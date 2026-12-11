$ErrorActionPreference = 'SilentlyContinue'
"proxy_lines=" + (@(Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_.Trim() -ne '' }).Count)
"gateway=" + (([regex]::Match((Get-Content 'C:\px-signup\proxy.txt -TotalCount 1'), '@([^:@/]+:\d+)')).Groups[1].Value)
"--- webview2_host.log: proxy decisions (last 12) ---"
Get-Content 'C:\px-signup\webview2_host.log' -Tail 400 |
  Select-String -Pattern 'proxy set|DIRECT|proxy auth|proxy_config' |
  Select-Object -Last 12 | ForEach-Object { "  " + $_.Line.Trim() }
"--- last 8 result records (kind + ip) ---"
$tail = Get-Content 'C:\px-signup\cdp_live.jsonl' -Tail 8
foreach ($l in $tail) {
  try { $d = $l | ConvertFrom-Json; "  " + $d.kind + "  ip=" + $d.ip } catch {}
}
"--- last 300 records: ip distribution ---"
$c = @{}
Get-Content 'C:\px-signup\cdp_live.jsonl' -Tail 300 | ForEach-Object {
  try { $d = $_ | ConvertFrom-Json; $k = ".".join(($d.ip -split '\.')[0..1]); $c[$k]++ } catch {}
}
$c.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 6 | ForEach-Object { "  " + $_.Key + " = " + $_.Value }
