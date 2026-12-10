$p = 'http://127.0.0.1:40000'
try {
    $r = Invoke-WebRequest 'https://www.roblox.com/createaccount' -Proxy $p -TimeoutSec 25 -UseBasicParsing
    "site_code=" + $r.StatusCode + " len=" + $r.Content.Length
} catch {
    "site_fail " + $_.Exception.Message
}
try {
    $i = Invoke-RestMethod 'https://api.ipify.org?format=json' -Proxy $p -TimeoutSec 20
    "exit_ip=" + $i.ip
} catch {
    "ip_fail " + $_.Exception.Message
}
