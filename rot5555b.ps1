$py = 'C:\Program Files\Python313\python.exe'
$p = Start-Process -FilePath $py -ArgumentList @('C:\px-signup\rot_one.py','127.0.0.1:5555') -RedirectStandardOutput C:\px-signup\rotq_5555b.txt -RedirectStandardError C:\px-signup\rotq_5555b.err -WindowStyle Hidden -PassThru
$p | Wait-Process
'fin ' + (Get-Date -Format 'HH:mm:ss') | Out-File C:\px-signup\rotq_5555b.txt -Append -Encoding ascii
