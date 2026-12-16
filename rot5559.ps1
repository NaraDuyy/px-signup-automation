$py = 'C:\Program Files\Python313\python.exe'
'{"idx": 150}' | Out-File C:\px-signup\vpn\rot_5559.json -Encoding ascii
$p = Start-Process -FilePath $py -ArgumentList @('C:\px-signup\rot_one.py','127.0.0.1:5559') -RedirectStandardOutput C:\px-signup\rotp_5559b.txt -RedirectStandardError C:\px-signup\rotp_5559b.err -WindowStyle Hidden -PassThru
$p | Wait-Process
'fin ' + (Get-Date -Format 'HH:mm:ss') | Out-File C:\px-signup\rotp_5559b.txt -Append -Encoding ascii
