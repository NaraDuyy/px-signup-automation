$py = 'C:\Program Files\Python313\python.exe'
& $py 'C:\px-signup\int_probe2.py' 2>&1 | Out-File 'C:\px-signup\int_probe2_run.txt' -Encoding ascii
