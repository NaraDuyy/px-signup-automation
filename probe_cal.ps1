$ErrorActionPreference = 'SilentlyContinue'
function Run($m, $w) {
    Set-Content -Path 'C:\px-signup\mode.txt' -Value $m -NoNewline -Encoding ASCII
    schtasks /run /tn px_cycle | Out-Null
    Start-Sleep -Seconds $w
}
Run 'c:450:156:250' 7
Run 'c:678:426:350' 8
Run 'c:640:390:300' 8
Run 'v:pwmarker' 9
"--- log tail ---"
Get-Content 'C:\px-signup\pxcycle.log' -Tail 8
