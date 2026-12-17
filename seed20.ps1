$out = 'C:\px-signup\seed20.txt'
('seed ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
foreach ($i in 10..19) {
  $p = 5555 + 2 * $i
  $idx = 200 + ($i - 10) * 10
  ('{"idx": ' + $idx + '}') | Out-File ('C:\px-signup\vpn\rot_' + $p + '.json') -Encoding ascii -NoNewline
  ('rot_' + $p + ' idx=' + $idx) | Out-File $out -Append -Encoding ascii
}
'done' | Out-File $out -Append -Encoding ascii
