$ErrorActionPreference = 'SilentlyContinue'
function Run($m, $w) {
    Set-Content -Path 'C:\px-signup\mode.txt' -Value $m -NoNewline -Encoding ASCII
    schtasks /run /tn px_cycle | Out-Null
    Start-Sleep -Seconds $w
}
Run 'c:640:336:300' 8
Run 'v:zqtest12345' 9
Run 'c:640:375:300' 8
Run 'v:TestPass123' 9
"--- log tail ---"
Get-Content 'C:\px-signup\pxcycle.log' -Tail 8
