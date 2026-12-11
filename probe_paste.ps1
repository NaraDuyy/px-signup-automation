$ErrorActionPreference = 'SilentlyContinue'
$dir = 'C:\px-signup'
function Run($m, $wait) {
    Set-Content -Path "$dir\mode.txt" -Value $m -NoNewline -Encoding ASCII
    schtasks /run /tn px_cycle | Out-Null
    Start-Sleep -Seconds $wait
    "  ran mode=$m"
}
Run 'open' 6
Run 'c:682,340' 3
Run 'v:zqtest12345' 4
Run 'shot' 4
"--- pxrun.out tail 30 ---"
Get-Content "$dir\pxrun.out" -Tail 30
"--- newest png ---"
Get-ChildItem "$dir\*.png" | Sort-Object LastWriteTime -Descending | Select-Object -First 1 |
    ForEach-Object { $_.Name + "  " + $_.Length + "  " + $_.LastWriteTime.ToString('HH:mm:ss') }
