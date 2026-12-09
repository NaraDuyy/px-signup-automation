$log = 'C:\px-signup\beta_look.txt'
"=== " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue
foreach ($x in $p) {
    "pid=" + $x.Id + " sess=" + $x.SessionId + " title=[" + $x.MainWindowTitle + "] mem_mb=" + [Math]::Round($x.WorkingSet64/1MB) + " hwnd=" + $x.MainWindowHandle | Out-File $log -Append -Encoding ascii
}
$all = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue
$wv = $all | Where-Object { $_.Name -eq 'msedgewebview2.exe' }
$appwv = $wv | Where-Object { $_.CommandLine -match 'WebView2-instances' }
"wv2_total=" + @($wv).Count + " app_wv2=" + @($appwv).Count | Out-File $log -Append -Encoding ascii
foreach ($w in ($appwv | Select-Object -First 3)) {
    "  appwv pid=" + $w.ProcessId + " parent=" + $w.ParentProcessId | Out-File $log -Append -Encoding ascii
}
try {
    Add-Type -AssemblyName UIAutomationClient
    Add-Type -AssemblyName UIAutomationTypes
    $root = [System.Windows.Automation.AutomationElement]::RootElement
    $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ProcessIdProperty, $p[0].Id)
    $win = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $cond)
    if ($win) {
        "uia_window=" + $win.Current.Name + " class=" + $win.Current.ClassName | Out-File $log -Append -Encoding ascii
        $kids = $win.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
        "uia_descendants=" + $kids.Count | Out-File $log -Append -Encoding ascii
        $i = 0
        foreach ($k in $kids) {
            if ($i -ge 40) { break }
            $n = $k.Current.Name
            if ($n) { "  [" + $k.Current.ControlType.ProgrammaticName.Replace('ControlType.', '') + "] " + $n.Substring(0, [Math]::Min(70, $n.Length)) | Out-File $log -Append -Encoding ascii }
            $i++
        }
    } else {
        "uia_window=none" | Out-File $log -Append -Encoding ascii
    }
} catch {
    "uia_err " + $_.Exception.Message.Substring(0, [Math]::Min(90, $_.Exception.Message.Length)) | Out-File $log -Append -Encoding ascii
}
try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $b = New-Object Drawing.Bitmap 1920, 1080
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
    $b.Save('C:\px-signup\beta_win.png')
    $g.Dispose(); $b.Dispose()
    "shot=ok" | Out-File $log -Append -Encoding ascii
} catch {
    "shot_err " + $_.Exception.Message.Substring(0, [Math]::Min(90, $_.Exception.Message.Length)) | Out-File $log -Append -Encoding ascii
}
