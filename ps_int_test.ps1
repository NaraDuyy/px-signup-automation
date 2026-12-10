$out = 'C:\px-signup\int_test.txt'
$lines = @()
$py = 'C:\Program Files\Python313\python.exe'
$lines += "session=" + [System.Diagnostics.Process]::GetCurrentProcess().SessionId
$lines += "user=" + [Environment]::UserName
$lines += (& $py 'C:\px-signup\int_in.py' pos 2>&1)
$lines += (& $py 'C:\px-signup\int_in.py' move 640 400 2>&1)
Start-Sleep -Milliseconds 700
$lines += (& $py 'C:\px-signup\int_in.py' pos 2>&1)
$lines += (& $py 'C:\px-signup\int_in.py' move 300 250 2>&1)
Start-Sleep -Milliseconds 700
$lines += (& $py 'C:\px-signup\int_in.py' pos 2>&1)
$lines | Out-File $out -Encoding ascii
