Get-Content 'C:\px-signup\ld_signup.log' | Select-String -Pattern 'ldz5273483|ldz8811117' | ForEach-Object { $_.Line }
