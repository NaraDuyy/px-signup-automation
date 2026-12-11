$py = 'C:\Program Files\Python313\python.exe'
Remove-Item 'C:\px-signup\rt_err.txt', 'C:\px-signup\rt_out.txt' -Force -ErrorAction SilentlyContinue
$p = Start-Process -FilePath $py -ArgumentList 'C:\px-signup\relay_aw.py', '--port', '18095', '--line', '1', '--session', 'testabc' -RedirectStandardError 'C:\px-signup\rt_err.txt' -RedirectStandardOutput 'C:\px-signup\rt_out.txt' -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 6
"alive=" + (-not $p.HasExited)
"listen=" + ((Get-NetTCPConnection -LocalPort 18095 -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count)
if (Test-Path 'C:\px-signup\rt_err.txt') { "err=" + (((Get-Content 'C:\px-signup\rt_err.txt') -join ' ').Trim()) }
if (Test-Path 'C:\px-signup\rt_out.txt') { "out=" + (((Get-Content 'C:\px-signup\rt_out.txt') -join ' ').Trim()) }
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
"py_ver=" + ((& $py --version 2>&1) -join ' ')
