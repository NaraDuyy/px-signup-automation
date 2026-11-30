Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$AE = [System.Windows.Automation.AutomationElement]

function Find-ByTypeAndName($root, $typeName, $name) {
  $all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
  foreach ($el in $all) {
    if (($el.Current.ControlType.ProgrammaticName -like "*$typeName") -and ($el.Current.Name -eq $name)) { return $el }
  }
  return $null
}

# 1) dismiss the trial warning if present
$warn = $null
foreach ($w in (Get-Process | Where-Object { $_.MainWindowTitle -match "ServiceManager|Proxifier" })) {
  $r = $AE::FromHandle($w.MainWindowHandle)
  $btn = Find-ByTypeAndName $r "Pane" "OK"
  if ($btn -and $w.MainWindowTitle -match "ServiceManager") { $warn = $btn; "found warning OK" }
}
if ($warn) {
  try { ($warn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)).Invoke(); "clicked OK" } catch { "ok invoke failed" }
  Start-Sleep -Seconds 2
}

# 2) press "Import configuration from profile file to service..."
$sm = Get-Process ServiceManager -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $sm) { "no servicemanager"; exit 1 }
$root = $AE::FromHandle($sm.MainWindowHandle)
$imp = Find-ByTypeAndName $root "Pane" "Import configuration from profile file to service..."
if (-not $imp) { "import button not found"; exit 1 }
try { ($imp.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)).Invoke(); "import invoked" } catch { "import invoke failed: " + $_.Exception.Message }
