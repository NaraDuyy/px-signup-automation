$ErrorActionPreference = 'SilentlyContinue'
"--- refill180.bat ---"
if (Test-Path 'C:\px-signup\refill180.bat') { Get-Content 'C:\px-signup\refill180.bat' -TotalCount 25 } else { "missing" }
"--- files that mention vault ---"
Get-ChildItem 'C:\px-signup' -File | Where-Object { $_.Name -match 'proxy|pool|refill|vault' } |
  ForEach-Object { "  " + $_.Name + " " + $_.Length + " " + $_.LastWriteTime.ToString('MM-dd HH:mm') }
"--- host:port found in any backup pool (no creds printed) ---"
Get-ChildItem 'C:\px-signup\*.txt','C:\px-signup\*.bak' -ErrorAction SilentlyContinue | ForEach-Object {
  $c = Get-Content $_.FullName -ErrorAction SilentlyContinue
  $hp = @()
  foreach ($l in $c) { $m = [regex]::Match($l, '@([^:@/]+:\d+)'); if ($m.Success) { $hp += $m.Groups[1].Value } }
  if ($hp.Count -gt 0) { "  " + $_.Name + " lines=" + $hp.Count + " hp=" + (($hp | Select-Object -Unique) -join ',') }
}
"--- pool_refill.log tail ---"
Get-Content 'C:\px-signup\pool_refill.log' -Tail 6
