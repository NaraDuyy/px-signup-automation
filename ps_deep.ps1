$ErrorActionPreference = "Continue"
Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" |
    Where-Object { $_.CommandLine -match 'cdp_loop\.bat' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
    Where-Object { $_.CommandLine -match 'run_cdp_live\.py|webview2_host\.py|stealth_driver\.py' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 3
Write-Output ("wv2 before=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count)
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 6
Write-Output ("wv2 after=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count)
$temp = [IO.Path]::GetTempPath()
$dirs = @(Get-ChildItem $temp -Directory -Filter 'wv2_live_*' -ErrorAction SilentlyContinue)
Write-Output ("profiles=" + $dirs.Count)
foreach ($d in $dirs) { try { Remove-Item $d.FullName -Recurse -Force -ErrorAction Stop } catch {} }
Write-Output ("profiles_left=" + @(Get-ChildItem $temp -Directory -Filter 'wv2_live_*' -ErrorAction SilentlyContinue).Count)

Start-Process -FilePath "cmd.exe" -ArgumentList '/c', 'C:\px-signup\cdp_loop.bat' `
    -WorkingDirectory 'C:\px-signup' -WindowStyle Hidden
Start-Sleep -Seconds 50
$up = 0
foreach ($p in 9240..9287) {
    $c = New-Object System.Net.Sockets.TcpClient
    try {
        $ok = $c.ConnectAsync('127.0.0.1', $p).Wait(250)
        if ($ok -and $c.Connected) { $up++ }
    } catch {}
    finally { $c.Close() }
}
Write-Output ("ports_up=" + $up)
$runner = Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
    Where-Object { $_.CommandLine -match 'run_cdp_live\.py' } | Select-Object -First 1
Write-Output ("runner=" + $(if ($runner) { $runner.ProcessId } else { 'none' }))
