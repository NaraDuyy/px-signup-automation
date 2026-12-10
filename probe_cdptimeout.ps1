$ErrorActionPreference = 'SilentlyContinue'
$py = 'C:\Program Files\Python313\python.exe'
$code = @'
import requests, socket, time
for port in (9240, 9241, 9242, 9243, 9244):
    try:
        s = socket.create_connection(("127.0.0.1", port), timeout=5)
        tcp = "tcp_ok"
        s.close()
    except Exception as e:
        tcp = "tcp_" + type(e).__name__
    row = [str(port), tcp]
    for tmo in (2, 6):
        s = requests.Session(); s.trust_env = False
        t0 = time.time()
        try:
            r = s.get(f"http://127.0.0.1:{port}/json/list", timeout=tmo)
            row.append(f"req{tmo}={r.status_code}@{time.time()-t0:.1f}s")
        except Exception as e:
            row.append(f"req{tmo}={type(e).__name__}@{time.time()-t0:.1f}s")
    print(" ".join(row))
'@
Set-Content -Path 'C:\px-signup\_cdp2.py' -Value $code -Encoding ASCII
& $py 'C:\px-signup\_cdp2.py'
"--- curl for the same range ---"
9240..9244 | ForEach-Object {
    $c = & curl.exe -s -o NUL -w "%{http_code}" --noproxy '*' --max-time 3 "http://127.0.0.1:$_/json/list"
    "  curl $_ = $c"
}
