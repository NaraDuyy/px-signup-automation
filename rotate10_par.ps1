$py = 'C:\Program Files\Python313\python.exe'
$serials = @('5559','5563','5565','5567','5569','5571','5573')
'start ' + (Get-Date -Format 'HH:mm:ss') | Out-File C:\px-signup\rotate10_par.txt -Encoding ascii
$procs = @()
foreach ($s in $serials) {
  $o = 'C:\px-signup\rotp_' + $s + '.txt'
  $e = 'C:\px-signup\rotp_' + $s + '.err'
  $p = Start-Process -FilePath $py -ArgumentList @('C:\px-signup\rot_one.py', ('127.0.0.1:' + $s)) -RedirectStandardOutput $o -RedirectStandardError $e -WindowStyle Hidden -PassThru
  $procs += $p
  ('started ' + $s + ' pid=' + $p.Id) | Out-File C:\px-signup\rotate10_par.txt -Append -Encoding ascii
}
$procs | Wait-Process
'done ' + (Get-Date -Format 'HH:mm:ss') | Out-File C:\px-signup\rotate10_par.txt -Append -Encoding ascii
