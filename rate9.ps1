$log = 'C:\px-signup\rate9.txt'
$mins = Select-String -Path C:\px-signup\cdp_live.log -Pattern '\[1m\]' -ErrorAction SilentlyContinue | Select-Object -Last 8
"--- per-minute ---" | Out-File $log -Encoding ascii
$mins | ForEach-Object { $_.Line } | Out-File $log -Append -Encoding ascii
"--- created today ---" | Out-File $log -Append -Encoding ascii
$today = (Get-Date).ToString('yyyy-MM-dd')
$c = Get-Content C:\px-signup\created.txt -ErrorAction SilentlyContinue
"created_total=" + @($c).Count | Out-File $log -Append -Encoding ascii
"seeded_lines=" + @(Select-String -Path C:\px-signup\live_*.log -Pattern 'seeded from template' -ErrorAction SilentlyContinue).Count | Out-File $log -Append -Encoding ascii
$sp = Get-ChildItem $env:TEMP -Directory -Filter 'wv2_live_*' -ErrorAction SilentlyContinue
"slot_dirs=" + @($sp).Count | Out-File $log -Append -Encoding ascii
$full = $sp | Where-Object { (Get-ChildItem $_.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object).Count -gt 300 }
"slot_dirs_populated=" + @($full).Count | Out-File $log -Append -Encoding ascii
