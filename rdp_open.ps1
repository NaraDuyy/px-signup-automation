param([string]$Mode = 'open')

Add-Type -Path 'C:\px-signup\ui3.dll'
$Log = 'C:\px-signup\rdp.log'
function L([string]$m) { ("{0} [{1}] {2}" -f (Get-Date -Format 'HH:mm:ss'), $Mode, $m) | Add-Content -Path $Log -Encoding UTF8 }

function Shot([string]$name) {
  try {
    Add-Type -AssemblyName System.Drawing
    $b = New-Object System.Drawing.Bitmap 1920, 1080
    $g = [System.Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
    $b.Save("C:\px-signup\$name")
    $g.Dispose(); $b.Dispose()
    L "shot=$name"
  } catch { L "shot_fail=$name" }
}

function Fg([string]$cls) {
  [void][UI3]::DpiAware()
  for ($i = 0; $i -lt 6; $i++) {
    if ([UI3]::Activate($cls)) { Start-Sleep -Milliseconds 500; return $true }
    Start-Sleep -Milliseconds 600
  }
  return $false
}

function Key([int]$vk) {
  [UI3]::ScanKey([uint16]$vk, $true, $false)
  Start-Sleep -Milliseconds 60
  [UI3]::ScanKey([uint16]$vk, $false, $false)
  Start-Sleep -Milliseconds 120
}

switch ($Mode) {

  'open' {
    Get-Process mstsc -ErrorAction SilentlyContinue | ForEach-Object { $_.Kill() }
    Start-Sleep -Seconds 2
    Start-Process 'mstsc.exe' -ArgumentList 'C:\px-signup\h10.rdp'
    $h = 0
    for ($i = 0; $i -lt 25; $i++) {
      Start-Sleep -Seconds 1
      $h = [UI3]::FindWindowByClass('TscShellContainerClass')
      if ($h -ne 0) { break }
    }
    L "mstsc_hwnd=$h at $($i)s"
    Start-Sleep -Seconds 5
    [void](Fg 'TscShellContainerClass')
    Shot 'r1.png'
    L 'END'
  }

  'login' {
    [void](Fg 'TscShellContainerClass')
    Key 0x0D
    Start-Sleep -Seconds 3
    Shot 'r2.png'
    Start-Sleep -Seconds 6
    Shot 'r3.png'
    L 'END'
  }

  'flow' {
    [void](Fg 'TscShellContainerClass')
    Shot 'f0.png'
    [UI3]::ClickVD(676, 426, 300)
    Start-Sleep -Milliseconds 2500
    Shot 'f1.png'
    [UI3]::ClickVD(676, 320, 300)
    Start-Sleep -Milliseconds 1000
    L ('u=' + [UI3]::TypeScanUni('testuser123'))
    Start-Sleep -Milliseconds 800
    [UI3]::ClickVD(676, 398, 300)
    Start-Sleep -Milliseconds 1000
    L ('p=' + [UI3]::TypeScanUni('abc12345x'))
    Start-Sleep -Milliseconds 1200
    Shot 'f2.png'
    L 'END'
  }

  'shot' {
    [void](Fg 'TscShellContainerClass')
    Shot 'r_now.png'
    L 'END'
  }
}
