$ErrorActionPreference = 'SilentlyContinue'
$hosts = @(
 'https://auth.roblox.com/v2/login',
 'https://users.roblox.com/v1/users/1',
 'https://apis.roblox.com/universal-app-configuration/v1/behaviors/signup/content',
 'https://www.roblox.com/',
 'https://apis.roblox.com/'
)
foreach ($h in $hosts) {
    $c = & cmd.exe /c ("curl.exe -sS -o NUL -w `"code=%{http_code} t=%{time_total}`" --max-time 20 `"" + $h + "`" 2>&1")
    "  " + $h + " -> " + $c
}
