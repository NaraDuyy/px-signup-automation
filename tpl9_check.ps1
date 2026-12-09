$ErrorActionPreference = 'SilentlyContinue'
"wv_now=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count | Out-File C:\px-signup\tpl9.txt -Encoding ascii
"py_now=" + @(Get-CimInstance Win32_Process -Filter "Name='python.exe'").Count | Out-File C:\px-signup\tpl9.txt -Append -Encoding ascii
"proxy_lines=" + @(Get-Content C:\px-signup\proxy.txt).Count | Out-File C:\px-signup\tpl9.txt -Append -Encoding ascii
$seed = @(Select-String -Path C:\px-signup\live_*.log -Pattern 'seeded from template' -ErrorAction SilentlyContinue)
"seeded_lines=" + $seed.Count | Out-File C:\px-signup\tpl9.txt -Append -Encoding ascii
$miss = @(Select-String -Path C:\px-signup\live_*.log -Pattern 'WV2_TEMPLATE (missing|not found)|template not found' -ErrorAction SilentlyContinue)
"tpl_problems=" + $miss.Count | Out-File C:\px-signup\tpl9.txt -Append -Encoding ascii
"jsonl_rows=" + @(Get-Content C:\px-signup\cdp_live.jsonl -ErrorAction SilentlyContinue).Count | Out-File C:\px-signup\tpl9.txt -Append -Encoding ascii
"--- cdplog tail ---" | Out-File C:\px-signup\tpl9.txt -Append -Encoding ascii
Get-Content C:\px-signup\cdp_live.log -Tail 10 | Out-File C:\px-signup\tpl9.txt -Append -Encoding ascii
"--- host log tail ---" | Out-File C:\px-signup\tpl9.txt -Append -Encoding ascii
$hl = Get-ChildItem C:\px-signup\live_*_host.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($hl) {
    Get-Content $hl.FullName -Tail 8 | Out-File C:\px-signup\tpl9.txt -Append -Encoding ascii
}
