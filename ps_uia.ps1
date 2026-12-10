$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$out = 'C:\px-signup\uia.txt'
$lines = @()
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
$lines += "pid=" + $p.Id + " hwnd=" + $p.MainWindowHandle
$root = [System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
$lines += "root=" + $root.Current.Name + " class=" + $root.Current.ClassName
$all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
$lines += "descendants=" + $all.Count
$lines += "--- named elements (first 60) ---"
$n = 0
foreach ($e in $all) {
    $nm = $e.Current.Name
    if ([string]::IsNullOrWhiteSpace($nm)) { continue }
    $r = $e.Current.BoundingRectangle
    $lines += ("  [" + $e.Current.ControlType.ProgrammaticName.Replace('ControlType.', '') + "] '" + $nm + "' class=" + $e.Current.ClassName + " rect=" + [int]$r.X + "," + [int]$r.Y + "," + [int]$r.Width + "x" + [int]$r.Height)
    $n++
    if ($n -ge 60) { break }
}
# does the tree expose editable value patterns?
$editCond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::Edit)
$edits = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $editCond)
$lines += "edit_elements=" + $edits.Count
foreach ($e in $edits) {
    $vp = $null
    $has = $e.TryGetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern, [ref]$vp)
    $lines += ("  edit '" + $e.Current.Name + "' valuepattern=" + $has + " value='" + $(if ($has) { $vp.Current.Value } else { "" }) + "'")
}
# buttons on screen
$btnCond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::Button)
$btns = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $btnCond)
$lines += "button_elements=" + $btns.Count
foreach ($e in $btns) {
    $r = $e.Current.BoundingRectangle
    $ip = $null
    $has = $e.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$ip)
    $lines += ("  button '" + $e.Current.Name + "' invoke=" + $has + " rect=" + [int]$r.X + "," + [int]$r.Y + "," + [int]$r.Width + "x" + [int]$r.Height)
}
$lines | Out-File $out -Encoding utf8
