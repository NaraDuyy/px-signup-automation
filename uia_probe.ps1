Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName WindowsBase

$proc = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $proc) { "no client window"; exit 1 }
$hwnd = $proc.MainWindowHandle
"window: $($proc.MainWindowTitle) hwnd=$hwnd"

$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
if (-not $root) { "no automation element"; exit 1 }

$all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants,
                     [System.Windows.Automation.Condition]::TrueCondition)
"elements: $($all.Count)"
$i = 0
foreach ($el in $all) {
    $i++
    $name = $el.Current.Name
    $type = $el.Current.ControlType.ProgrammaticName
    $rect = $el.Current.BoundingRectangle
    if ($name -or $type -match "Button|Hyperlink|Text") {
        if ($true) {
            "  [$i] $type name='$name' rect=$([int]$rect.X),$([int]$rect.Y),$([int]$rect.Width)x$([int]$rect.Height)"
        }
    }
}
