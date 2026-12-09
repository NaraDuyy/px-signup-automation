$log = 'C:\px-signup\beta_nav.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$root = [System.Windows.Automation.AutomationElement]::RootElement
$kids = $root.FindAll([System.Windows.Automation.TreeScope]::Children, [System.Windows.Automation.Condition]::TrueCondition)
"top_windows=" + $kids.Count | Out-File $log -Append -Encoding ascii
foreach ($k in $kids) {
    $n = $k.Current.Name; $c = $k.Current.ClassName
    if ($n -or $c) { "  [" + $c + "] " + $n + " pid=" + $k.Current.ProcessId | Out-File $log -Append -Encoding ascii }
}
$dlg = $null
foreach ($k in $kids) {
    if ($k.Current.Name -match 'gaming|Xbox') { $dlg = $k }
}
if ($dlg) {
    "dialog_found=" + $dlg.Current.Name | Out-File $log -Append -Encoding ascii
    $btns = $dlg.FindAll([System.Windows.Automation.TreeScope]::Descendants,
             (New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,
              [System.Windows.Automation.ControlType]::Button)))
    "dialog_buttons=" + $btns.Count | Out-File $log -Append -Encoding ascii
    foreach ($b in $btns) {
        "  btn=" + $b.Current.Name | Out-File $log -Append -Encoding ascii
        if ($b.Current.Name -eq 'OK') {
            $ip = $b.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
            $ip.Invoke()
            "invoked_OK" | Out-File $log -Append -Encoding ascii
        }
    }
} else {
    "dialog_found=none" | Out-File $log -Append -Encoding ascii
}
Get-Process powershell_ise -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
$v = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\Versions') -Directory -ErrorAction SilentlyContinue |
     Sort-Object LastWriteTime -Descending | Select-Object -First 1
$exe = Join-Path $v.FullName 'RobloxPlayerBeta.exe'
$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = '--remote-debugging-port=9333'
Start-Process -FilePath $exe -ArgumentList 'https://www.roblox.com/createaccount' -ErrorAction SilentlyContinue
"launched_with_url" | Out-File $log -Append -Encoding ascii
Start-Sleep -Seconds 35
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | ForEach-Object {
    "  pid=" + $_.Id + " title=[" + $_.MainWindowTitle + "] mem_mb=" + [Math]::Round($_.WorkingSet64/1MB) | Out-File $log -Append -Encoding ascii
}
try {
    $r = Invoke-WebRequest 'http://127.0.0.1:9333/json/list' -TimeoutSec 5 -UseBasicParsing
    "cdp=up" | Out-File $log -Append -Encoding ascii
    $r.Content.Substring(0, [Math]::Min(500, $r.Content.Length)) | Out-File $log -Append -Encoding ascii
} catch { "cdp=down" | Out-File $log -Append -Encoding ascii }
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\beta_nav.png')
$g.Dispose(); $b.Dispose()
"shot=ok" | Out-File $log -Append -Encoding ascii
