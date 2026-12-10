param(
  [int]$X = 0,
  [int]$Y = 0,
  [int]$HoldMs = 90,
  [string]$Text = '',
  [string]$Keys = '',
  [string]$Shot = '',
  [int]$SettleMs = 1500,
  [string]$Log = 'C:\px-signup\act.txt'
)

$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

if ($fg) {
  if ($X -gt 0 -and $Y -gt 0) {
    [UI3]::ClickVD($X, $Y, $HoldMs)
    L ("clicked " + $X + "," + $Y)
    Start-Sleep -Milliseconds $SettleMs
  }
  if ($Text -ne '') {
    $n = [UI3]::TypeScan($Text)
    L ("typed=" + $n)
    Start-Sleep -Milliseconds 600
  }
  if ($Keys -ne '') {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.SendKeys]::SendWait($Keys)
    L ("keys=" + $Keys)
    Start-Sleep -Milliseconds 800
  }
} else {
  L 'activation-failed'
}

$out -join "`r`n" | Set-Content -Path $Log -Encoding UTF8

if ($Shot -ne '') {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($Shot)
  $g.Dispose(); $b.Dispose()
}
