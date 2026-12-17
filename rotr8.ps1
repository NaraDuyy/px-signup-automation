$py = 'C:\Program Files\Python313\python.exe'
$serials = @('127.0.0.1:5575', '127.0.0.1:5579', '127.0.0.1:5581', '127.0.0.1:5585', '127.0.0.1:5587', '127.0.0.1:5589', '127.0.0.1:5591', '127.0.0.1:5593')
$procs = @()
foreach ($s in $serials) {
  $p = $s.Split(':')[1]
  $procs += Start-Process -FilePath $py -ArgumentList @('C:\px-signup\rot_one.py', $s) -RedirectStandardOutput ('C:\px-signup\rotw_' + $p + '.txt') -RedirectStandardError ('C:\px-signup\rotw_' + $p + '.err') -WindowStyle Hidden -PassThru
}
$procs | Wait-Process
('rotr8 done ' + (Get-Date -Format 'HH:mm:ss')) | Out-File 'C:\px-signup\rotw_done.txt' -Encoding ascii
