Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$p = Get-Process Proxifier -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $p) { "no proxifier"; exit }
"title=" + $p.MainWindowTitle + " hwnd=" + $p.MainWindowHandle
$root = [System.Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
$cond = New-Object System.Windows.Automation.Condition -ArgumentList ([System.Windows.Automation.AutomationElement]::ControlTypeProperty)
$walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
$all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
"descendants=" + $all.Count
foreach ($el in $all) {
  $ct = $el.Current.ControlType.ProgrammaticName
  $nm = $el.Current.Name
  if ($ct -like "*Button*") { "BUTTON: " + $nm }
}
foreach ($el in $all) {
  $ct = $el.Current.ControlType.ProgrammaticName
  $nm = $el.Current.Name
  if ($ct -like "*Button*" -and ($nm -match "OK|Continue|Agree|Start|Yes|Close|Trial")) {
    try {
      $pat = $el.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
      $pat.Invoke()
      "clicked: " + $nm
      break
    } catch { "invoke failed on " + $nm + ": " + $_.Exception.Message }
  }
}
