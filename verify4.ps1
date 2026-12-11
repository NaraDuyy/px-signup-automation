$users = @('ldz9465439', 'ldz1229247', 'ldz8524635', 'ldz4093042')
foreach ($u in $users) {
    $body = '{"usernames":["' + $u + '"],"excludeBannedUsers":false}'
    $r = & curl.exe -s --max-time 25 -x http://127.0.0.1:18080 -H "Content-Type: application/json" -d $body "https://users.roblox.com/v1/usernames/users"
    $j = ($r -join '')
    $id = [regex]::Match($j, '"id":(\d+)').Groups[1].Value
    $nm = [regex]::Match($j, '"name":"([^"]+)"').Groups[1].Value
    "$u => name=$nm id=$id"
}
