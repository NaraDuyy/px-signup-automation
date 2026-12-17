$out = 'C:\px-signup\queue20.txt'
('queue ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
$lines = @(Get-Content 'C:\px-signup\new_cookies.txt' | Where-Object { $_ -match ':' })
('creds lines: ' + $lines.Count) | Out-File $out -Append -Encoding ascii
$names = @{}
foreach ($l in $lines) { $n = ($l -split ':', 2)[0].Trim(); if ($n) { $names[$n] = 1 } }
('unique names: ' + $names.Count) | Out-File $out -Append -Encoding ascii
$st = Get-Content 'C:\px-signup\autojoin_state.json' -Raw | ConvertFrom-Json
$sin = @{}
foreach ($p in $st.PSObject.Properties) { $sin[$p.Name] = $p.Value }
('state: ' + $sin.Count) | Out-File $out -Append -Encoding ascii
$claimFiles = @(Get-ChildItem 'C:\px-signup\claims' -Filter *.claim -ErrorAction SilentlyContinue)
$cl = @{}
foreach ($c in $claimFiles) { $cl[$c.BaseName] = $c.LastWriteTime }
('claims: ' + $claimFiles.Count) | Out-File $out -Append -Encoding ascii
$todoNew = 0; $todoRetry = 0
foreach ($n in $names.Keys) {
  if (-not $sin.ContainsKey($n)) { if (-not $cl.ContainsKey($n)) { $todoNew++ } }
}
foreach ($n in $sin.Keys) {
  $r = $sin[$n]
  if (($r.final -eq 'gate_fail' -or $r.final -eq 'no_play_dialog' -or $r.final -eq 'login_fail') -and ([int]$r.tries -lt 3)) {
    if (-not $cl.ContainsKey($n)) { $todoRetry++ }
  }
}
('todoNew (unprocessed, unclaimed): ' + $todoNew) | Out-File $out -Append -Encoding ascii
('todoRetry (retryable, unclaimed): ' + $todoRetry) | Out-File $out -Append -Encoding ascii
