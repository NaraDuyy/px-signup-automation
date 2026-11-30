Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$p = Get-Process ServiceManager -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $p) { "ServiceManager not running"; exit }
"title=[" + $p.MainWindowTitle + "] hwnd=" + $p.MainWindowHandle
$root = [System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
$all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
foreach ($el in $all) {
  $ct = $el.Current.ControlType.ProgrammaticName -replace "ControlType.",""
  $nm = $el.Current.Name
  if ($nm -and $nm.Trim().Length -gt 0) { "{0,-12} [{1}]" -f $ct, $nm }
}
