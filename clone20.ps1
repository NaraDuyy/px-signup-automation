$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$out = 'C:\px-signup\clone20.txt'
('start ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
foreach ($n in 10..19) {
  $name = 'leidian' + $n
  $r = & $lc copy --name $name --from 3 2>&1
  ('copy ' + $name + ' -> ' + ($r -join ' ') + ' at ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Append -Encoding ascii
}
(& $lc list2) | Out-File $out -Append -Encoding ascii
('done ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Append -Encoding ascii
