$hosts = @(
    'https://www.roblox.com/',
    'https://assetdelivery.roblox.com/v1/asset?id=72939112447593',
    'https://apis.roblox.com/authentication-service/v1/signup/metadata',
    'https://clientsettingscdn.roblox.com/v2/client-version/WindowsPlayer',
    'https://auth.roblox.com/v1/usernames/validate?context=Signup&username=vptest9182&birthday=1991-01-01',
    'https://apis.roblox.com/',
    'https://ecsv2.roblox.com/',
    'https://tracing.roblox.com/'
)
foreach ($h in $hosts) {
    $code = & curl.exe -s -m 20 -o NUL -w '%{http_code}' -x http://127.0.0.1:18080 $h
    $direct = & curl.exe -s -m 8 -o NUL -w '%{http_code}' $h
    "{0,-72} via_relay={1} direct={2}" -f $h, $code, $direct
}
