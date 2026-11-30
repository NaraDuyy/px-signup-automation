"host=" + $env:COMPUTERNAME
"py=" + (Test-Path "C:\Program Files\Python313\python.exe")
"wv2=" + (Test-Path "C:\Program Files (x86)\MicrosoftdgeWebView\Application")
"px=" + (Test-Path "C:\px-signup")
"free_GB=" + [math]::Round((Get-PSDrive C).Free/1GB,1)
