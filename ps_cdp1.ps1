$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\cdp1.txt'
$lines = @()
try {
    [Environment]::SetEnvironmentVariable('WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS', '--remote-debugging-port=9222', 'User')
    $lines += "env_user=" + [Environment]::GetEnvironmentVariable('WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS', 'User')
    Get-Process RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 4
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'roblox-player:1+launchmode:signup'
    $psi.UseShellExecute = $true
    $env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = '--remote-debugging-port=9222'
    Start-Process 'roblox-player:1+launchmode:signup'
    Start-Sleep -Seconds 30
    $lines += "roblox_procs=" + ((Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue) | Measure-Object).Count
    $r = Test-NetConnection -ComputerName 127.0.0.1 -Port 9222 -WarningAction SilentlyContinue
    $lines += "port9222=" + $r.TcpTestSucceeded
    try {
        $resp = Invoke-WebRequest -Uri 'http://127.0.0.1:9222/json/version' -UseBasicParsing -TimeoutSec 8
        $lines += "version=" + $resp.Content
    } catch {
        $lines += "version_err=" + $_.Exception.Message
    }
    try {
        $resp2 = Invoke-WebRequest -Uri 'http://127.0.0.1:9222/json/list' -UseBasicParsing -TimeoutSec 8
        $lines += "list_len=" + $resp2.Content.Length
        $lines += ("list_head=" + $resp2.Content.Substring(0, [Math]::Min(400, $resp2.Content.Length)))
    } catch {
        $lines += "list_err=" + $_.Exception.Message
    }
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
