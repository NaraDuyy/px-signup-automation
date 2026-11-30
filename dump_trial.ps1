Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$p = Get-Process Proxifier -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $p -or $p.MainWindowHandle -eq 0) { "no window"; exit }
$root = [System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
$all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
foreach ($el in $all) {
  $ct = $el.Current.ControlType.ProgrammaticName -replace "ControlType.",""
  $nm = $el.Current.Name
  $auto = $el.Current.AutomationId
  $rect = $el.Current.BoundingRectangle
  "{0,-12} name=[{1}] id=[{2}] rect={3},{4},{5},{6}" -f $ct, $nm, $auto, [int]$rect.X, [int]$rect.Y, [int]$rect.Width, [int]$rect.Height
}
