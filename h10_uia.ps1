param(
  [string]$Action = 'dump',
  [string]$Name = '',
  [string]$Value = '',
  [string]$Out = 'C:\px-signup\uia.txt',
  [string]$Shot = ''
)

$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

$lines = New-Object System.Collections.ArrayList
function Log([string]$m) { [void]$lines.Add($m) }

$root = [System.Windows.Automation.AutomationElement]::RootElement
$cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ClassNameProperty, 'WINDOWSCLIENT')
$win = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $cond)
if (-not $win) { $win = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond) }

if (-not $win) {
  'no WINDOWSCLIENT window' | Set-Content $Out
  if ($Shot) { Add-Type -AssemblyName System.Windows.Forms, System.Drawing; $b = New-Object System.Drawing.Bitmap 1920,1080; $g = [System.Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0,0,0,0,$b.Size); $b.Save($Shot) }
  return
}

Log ("window=" + $win.Current.Name + " rect=" + $win.Current.BoundingRectangle)

$all = $win.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
Log ("descendants=" + $all.Count)

foreach ($e in $all) {
  try {
    $c = $e.Current
    if ($c.Name -ne '' -or $c.AutomationId -ne '') {
      Log ("  [" + $c.ControlType.ProgrammaticName.Replace('ControlType.','') + "] name='" + $c.Name + "' id='" + $c.AutomationId + "' enabled=" + $c.IsEnabled + " offscreen=" + $c.IsOffscreen)
    }
  } catch {}
}

if ($Action -eq 'invoke' -and $Name -ne '') {
  $tc = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, $Name)
  $btn = $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $tc)
  if ($btn) {
    $pat = $null
    if ($btn.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$pat)) {
      $pat.Invoke()
      Log ("invoked '" + $Name + "'")
    } else {
      $c = $btn.Current.BoundingRectangle
      Log ("no-invoke-pattern for '" + $Name + "' rect=" + $c)
    }
  } else {
    Log ("not-found '" + $Name + "'")
  }
  Start-Sleep -Seconds 4
  $all2 = $win.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
  Log ("--- after invoke descendants=" + $all2.Count)
  foreach ($e in $all2) {
    try {
      $c = $e.Current
      if ($c.Name -ne '' -or $c.AutomationId -ne '') {
        Log ("  [" + $c.ControlType.ProgrammaticName.Replace('ControlType.','') + "] name='" + $c.Name + "' id='" + $c.AutomationId + "'")
      }
    } catch {}
  }
}

$lines -join "`r`n" | Set-Content -Path $Out -Encoding UTF8

if ($Shot) {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($Shot)
  $g.Dispose(); $b.Dispose()
}
