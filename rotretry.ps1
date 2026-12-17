param([string]$ser)
$py = 'C:\Program Files\Python313\python.exe'
$p = $ser.Split(':')[1]
$pr = Start-Process -FilePath $py -ArgumentList @('C:\px-signup\rot_one.py', $ser) -RedirectStandardOutput ('C:\px-signup\rotr_' + $p + '.txt') -RedirectStandardError ('C:\px-signup\rotr_' + $p + '.err') -WindowStyle Hidden -PassThru
$pr.WaitForExit()
('done ' + $p + ' ' + (Get-Date -Format 'HH:mm:ss')) | Out-File ('C:\px-signup\rotr_' + $p + '.done') -Encoding ascii
