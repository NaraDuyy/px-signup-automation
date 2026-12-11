$py = 'C:\Program Files\Python313\python.exe'
$code = @'
import socket
for h in ("na-dc.vaultproxies.com", "eu-dc.vaultproxies.com"):
    try:
        r = socket.getaddrinfo(h, 10808)
        ips = sorted(set(x[4][0] for x in r))
        print(h, "OK", ips)
    except Exception as e:
        print(h, "FAIL", e)
'@
Set-Content 'C:\px-signup\dns1.py' -Value $code -Encoding ASCII
& $py 'C:\px-signup\dns1.py'
