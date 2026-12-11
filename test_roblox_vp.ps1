$r1 = & curl.exe -s -m 30 -o NUL -w '%{http_code}' -x http://127.0.0.1:18080 'https://www.roblox.com/'
"roblox=$r1"
$u = 'https://auth.roblox.com/v1/usernames/validate?context=Signup&username=vpcheck7788&birthday=1991-01-01'
$r2 = & curl.exe -s -m 30 -o NUL -w '%{http_code}' -x http://127.0.0.1:18080 $u
"auth_validate=$r2"
$r3 = & curl.exe -s -m 30 -x http://127.0.0.1:18080 'https://auth.roblox.com/v1/usernames/validate?context=Signup&username=vpcheck7788&birthday=1991-01-01'
"body=$($r3 -join '')"
