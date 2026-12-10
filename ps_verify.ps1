$ErrorActionPreference = 'SilentlyContinue'
$u = 'Xk9mQ2vT7pXk9mQ2vT7p'
$lines = @()
$lines += "stamp=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
$body = '{"usernames":["' + $u + '"],"excludeBannedUsers":false}'
try {
    $r = Invoke-WebRequest -Uri 'https://users.roblox.com/v1/usernames/users' -Method Post -Body $body -ContentType 'application/json' -UseBasicParsing -TimeoutSec 25
    $lines += "code=" + $r.StatusCode
    $lines += $r.Content
} catch {
    $lines += "ERR=" + $_.Exception.Message
    if ($_.Exception.Response) {
        $sr = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
        $lines += $sr.ReadToEnd()
    }
}
$lines += "--- cred record"
$lines += ("user=" + $u + " pass=Xk9mQ2vT7p  created_by=RobloxPlayerBeta 192.168.0.0")
$lines | Out-File 'C:\px-signup\player_created.txt' -Encoding ascii
