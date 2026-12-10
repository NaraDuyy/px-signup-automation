$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\q10.txt'
$lines = @()
$run = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live' })
$lines += "launchers=" + $run.Count
$lines += ($run | ForEach-Object { "  " + $_.CommandLine })
$lines += "hosts=" + @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'webview2_host' }).Count
$lines += "wv2=" + @(Get-Process msedgewebview2).Count
$tail = Get-Content C:\px-signup\cdp_live.log -Tail 400
foreach ($k in 'refusal', 'host_gone', 'cdp_dead', 'created', 'timeout') {
    $lines += "  " + $k + "=" + @($tail | Select-String -Pattern $k).Count
}
$lines | Out-File $out -Encoding ascii
