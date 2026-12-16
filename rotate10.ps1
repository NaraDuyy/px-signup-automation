$py = 'C:\Program Files\Python313\python.exe'
$out = 'C:\px-signup\rotate10.txt'
('start ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
foreach ($s in @('5559','5563','5565','5567','5569','5571','5573')) {
  ('--- ' + $s + ' ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Append -Encoding ascii
  (& $py C:\px-signup\rot_one.py ('127.0.0.1:' + $s) 2>&1) | Out-File $out -Append -Encoding ascii
}
('done ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Append -Encoding ascii
