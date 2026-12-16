$py = 'C:\Program Files\Python313\python.exe'
'{"idx": 170}' | Out-File C:\px-signup\vpn\rot_5555.json -Encoding ascii
'{"idx": 175}' | Out-File C:\px-signup\vpn\rot_5557.json -Encoding ascii
$serials = @('5555','5557','5569')
$procs = @()
foreach ($s in $serials) {
  $o = 'C:\px-signup\rotq_' + $s + '.txt'
  $e = 'C:\px-signup\rotq_' + $s + '.err'
  $p = Start-Process -FilePath $py -ArgumentList @('C:\px-signup\rot_one.py', ('127.0.0.1:' + $s)) -RedirectStandardOutput $o -RedirectStandardError $e -WindowStyle Hidden -PassThru
  $procs += $p
}
$procs | Wait-Process
'done ' + (Get-Date -Format 'HH:mm:ss') | Out-File C:\px-signup\rotq_done.txt -Encoding ascii
