Get-Content 'C:\px-signup\ld_signup.log' | Select-String -Pattern 'harvest=|cookie_ok|signup_ok=True' | Select-Object -Last 18 | ForEach-Object { $_.Line }
