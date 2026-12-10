$ErrorActionPreference = 'SilentlyContinue'
$py = 'C:\Program Files\Python313\python.exe'
$code = @'
import requests, os
for port in (9240, 9241, 9242, 9245):
    s = requests.Session(); s.trust_env = False
    try:
        r = s.get(f"http://127.0.0.1:{port}/json/list", timeout=2)
        print(port, "alive", r.status_code)
    except Exception as e:
        print(port, "FAIL", type(e).__name__, str(e)[:80])
print("HTTP_PROXY=", os.environ.get("HTTP_PROXY"), "HTTPS_PROXY=", os.environ.get("HTTPS_PROXY"))
'@
$tmp = 'C:\px-signup\_cdpcheck.py'
Set-Content -Path $tmp -Value $code -Encoding ASCII
& $py $tmp
