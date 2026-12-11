$users = @('ldz9465439', 'ldz1229247', 'ldz8524635', 'ldz4093042')
foreach ($u in $users) {
    $r = & curl.exe -s --max-time 25 -x http://127.0.0.1:18080 -G --data-urlencode ("keyword=" + $u) --data "limit=10" "https://users.roblox.com/v1/users/search"
    $j = ($r -join '')
    if ($j -match '"name":"' + $u + '"') { $hit = 'FOUND' } else { $hit = 'MISS' }
    $id = [regex]::Match($j, '"id":(\d+)').Groups[1].Value
    "$u => $hit first_id=$id len=$($j.Length)"
}
