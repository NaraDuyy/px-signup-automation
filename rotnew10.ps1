$py = 'C:\Program Files\Python313\python.exe'
$serials = @()
foreach ($i in 10..19) { $serials += ('127.0.0.1:' + (5555 + 2 * $i)) }
$procs = @()
foreach ($s in $serials) {
  $p = $s.Split(':')[1]
  $procs += Start-Process -FilePath $py -ArgumentList @('C:\px-signup\rot_one.py', $s) -RedirectStandardOutput ('C:\px-signup\rotn_' + $p + '.txt') -RedirectStandardError ('C:\px-signup\rotn_' + $p + '.err') -WindowStyle Hidden -PassThru
}
$procs | Wait-Process
('rotnew10 done ' + (Get-Date -Format 'HH:mm:ss')) | Out-File 'C:\px-signup\rotn_done.txt' -Encoding ascii
