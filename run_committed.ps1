$u = 'ldz' + (Get-Random -Minimum 1000000 -Maximum 9999999)
$chars = (65..90) + (97..122) + (48..57)
$p = 'Aa1!' + (-join (1..14 | ForEach-Object { [char]($chars | Get-Random) }))
& powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\ld_signup.ps1 -U $u -P $p -Sess 1
"EXIT=$LASTEXITCODE user=$u"
