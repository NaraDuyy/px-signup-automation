param([string]$Mode = 'fill')

$ErrorActionPreference = 'Continue'
Add-Content -Path 'C:\px-signup\px_trace.txt' -Value ((Get-Date -Format 'HH:mm:ss') + " start mode=$Mode") -Encoding UTF8
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -Path 'C:\px-signup\wheel.dll'
Add-Type -Path 'C:\px-signup\wctl.dll'
Add-Content -Path 'C:\px-signup\px_trace.txt' -Value ((Get-Date -Format 'HH:mm:ss') + " types loaded") -Encoding UTF8

$Log = 'C:\px-signup\pxcycle.log'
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

function Win {
  # WINDOWSCLIENT stopped resolving on the current client build; fall back to the
  # largest visible window owned by RobloxPlayerBeta.
  $h = [UI3]::FindWindowByClass('WINDOWSCLIENT')
  if ($h -eq 0) { $h = [UI3]::FindWindowByProcess('RobloxPlayerBeta') }
  return $h
}

function Focus {
  [void][UI3]::DpiAware()
  for ($i = 0; $i -lt 8; $i++) {
    if ([UI3]::ActivateHandle([IntPtr](Win))) { Start-Sleep -Milliseconds 500; return $true }
    Start-Sleep -Milliseconds 600
  }
  L 'fg=False'
  return $false
}

function NewClient {
  taskkill /f /im RobloxPlayerBeta.exe 2>$null | Out-Null
  Start-Sleep -Seconds 3
  Remove-Item "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat" -Force -ErrorAction SilentlyContinue
  Start-Process 'wscript.exe' -ArgumentList 'C:\px-signup\rbx_launch.vbs' -WindowStyle Hidden
  for ($i = 0; $i -lt 45; $i++) {
    $h = Win
    if ($h -ne 0) {
      L "hwnd=$h at $($i*2)s"
      L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
      Start-Sleep -Seconds 2
      return $true
    }
    Start-Sleep -Seconds 2
  }
  L 'no_window'
  return $false
}

function Creds {
  $u = 'duy' + -join ((97..122) | Get-Random -Count 7 | ForEach-Object { [char]$_ })
  $alpha = 'abcdefghijkmnpqrstuvwxyzACDEFGHJKLMNPQRSTUVWXYZ23456789#@$%'
  $p = -join ((1..16) | ForEach-Object { $alpha[(Get-Random -Maximum $alpha.Length)] })
  Set-Content 'C:\px-signup\pc_user.txt' $u -Encoding ASCII
  Set-Content 'C:\px-signup\pc_pass.txt' $p -Encoding ASCII
  L "user=$u"
}

function Verify {
  $u = Get-Content 'C:\px-signup\pc_user.txt' -ErrorAction SilentlyContinue
  if (-not $u) { return }
  $body = @{ usernames = @($u); excludeBannedUsers = $true } | ConvertTo-Json
  try {
    $res = Invoke-RestMethod -Uri 'https://users.roblox.com/v1/usernames/users' -Method Post -Body $body -ContentType 'application/json' -Proxy 'http://127.0.0.1:8898' -TimeoutSec 45
    if ($res.data -and $res.data.Count -gt 0) {
      L ("VERIFIED user=$u id=" + $res.data[0].id)
      ("{0}:{1}" -f $u, (Get-Content 'C:\px-signup\pc_pass.txt')) | Add-Content 'C:\px-signup\created_route.txt' -Encoding UTF8
    } else { L "NOT_FOUND user=$u" }
  } catch { L ("verify_error " + $_.Exception.Message) }
}

switch ($Mode) {

  'open' {
    $h = Win
    if ($h -eq 0) { L 'no window'; L 'END'; break }
    L ('focus=' + [UI3]::ActivateHandle([IntPtr]$h))
    Start-Sleep -Milliseconds 500
    L ('pin=' + [WCTL]::RestoreSize([IntPtr]$h, 40,30,1280,860))
    Start-Sleep -Milliseconds 1200
    [UI3]::ClickVD(680, 424, 300)
    Start-Sleep -Milliseconds 2500
    L ('after=' + [WCTL]::RestoreSize([IntPtr]$h, 40,30,1280,860))
    Start-Sleep -Milliseconds 800
    Shot 'open_out.png'
    L 'END'
  }

  'pulse' {
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(680, 424, 250)
    Start-Sleep -Milliseconds 700
    [UI3]::ClickVD(680, 424, 300)
    Start-Sleep -Milliseconds 600; Shot 'u1.png'
    Start-Sleep -Milliseconds 1400; Shot 'u2.png'
    Start-Sleep -Milliseconds 2000; Shot 'u3.png'
    Start-Sleep -Milliseconds 3000; Shot 'u4.png'
    L 'END'
  }

  { $Mode -like 'v:*' } {
    $txt = ($Mode -split ':', 2)[1]
    L ('v_start=' + $txt)
    if (-not (Focus)) { L 'END'; break }
    L 'v_focused'
    Set-Clipboard -Value $txt
    L 'v_clipboard_set'
    Start-Sleep -Milliseconds 400
    [UI3]::KeyCtrl(0x41)
    Start-Sleep -Milliseconds 250
    [UI3]::KeyCtrl(0x56)
    Start-Sleep -Milliseconds 900
    L ('past=' + $txt)
    Shot 'v_out.png'
    L 'END'
  }

  { $Mode -like 's:*' } {
    $txt = ($Mode -split ':', 2)[1]
    if (-not (Focus)) { L 'END'; break }
    $n = [int]0
    foreach ($ch in $txt.ToCharArray()) {
      $n += [UI3]::TypeScanUni([string]$ch)
      Start-Sleep -Milliseconds 320
    }
    L ('slow_typed=' + $n + '/' + $txt.Length)
    Start-Sleep -Milliseconds 600
    Shot 's_out.png'
    L 'END'
  }

  { $Mode -like 'c:*' } {
    $p = $Mode -split ':'
    $x = [int]$p[1]; $y = [int]$p[2]
    $h = 250; if ($p.Count -gt 3) { $h = [int]$p[3] }
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD($x, $y, $h)
    Start-Sleep -Milliseconds 1200
    L "click=$x,$y,$h"
    Shot ("c_${x}_${y}.png")
    L 'END'
  }

  { $Mode -like 't:*' } {
    $txt = ($Mode -split ':', 2)[1]
    if (-not (Focus)) { L 'END'; break }
    L ('typed=' + [UI3]::TypeScanUni($txt) + ' ' + $txt)
    Start-Sleep -Milliseconds 900
    Shot 't_out.png'
    L 'END'
  }

  { $Mode -like 'k:*' } {
    $vk = [Convert]::ToInt32(($Mode -split ':')[1], 16)
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ScanKey([uint16]$vk, $true, $false)
    Start-Sleep -Milliseconds 60
    [UI3]::ScanKey([uint16]$vk, $false, $false)
    Start-Sleep -Milliseconds 1200
    L ('key=' + $vk)
    Shot 'k_out.png'
    L 'END'
  }

  # Keyboard-only navigation: keys:0D,09,41  (hex VKs, pressed in order).
  # The current client build is navigable without mouse input, so this is the
  # path to drive the signup form without relying on pinned geometry.
  { $Mode -like 'keys:*' } {
    $list = @((($Mode -split ':', 2)[1]) -split ',' | Where-Object { $_ })
    $h = Win
    if ($h -eq 0) { L 'no window'; L 'END'; break }
    L ('focus=' + [UI3]::ActivateHandle([IntPtr]$h))
    Start-Sleep -Milliseconds 600
    $n = 0
    foreach ($hex in $list) {
      try { $vk = [Convert]::ToInt32($hex.Trim(), 16) } catch { continue }
      [UI3]::ScanKey([uint16]$vk, $true, $false)
      Start-Sleep -Milliseconds 70
      [UI3]::ScanKey([uint16]$vk, $false, $false)
      Start-Sleep -Milliseconds 400
      $n++
    }
    L ("keys=$n/" + $list.Count + " [" + ($list -join ',') + "]")
    Start-Sleep -Milliseconds 1200
    Shot 'keys_out.png'
    L 'END'
  }

  # Virtual-key variants: vkeys:1B / vtxt:hello - same idea but with real VK events,
  # which is what the engine reads.
  { $Mode -like 'vkeys:*' } {
    $list = @((($Mode -split ':', 2)[1]) -split ',' | Where-Object { $_ })
    $h = Win
    if ($h -eq 0) { L 'no window'; L 'END'; break }
    L ('focus=' + [UI3]::ActivateHandle([IntPtr]$h))
    Start-Sleep -Milliseconds 600
    foreach ($hex in $list) {
      try { $vk = [Convert]::ToInt32($hex.Trim(), 16) } catch { continue }
      [UI3]::VkKey([uint16]$vk, $true)
      Start-Sleep -Milliseconds 60
      [UI3]::VkKey([uint16]$vk, $false)
      Start-Sleep -Milliseconds 400
    }
    L ("vkeys [" + ($list -join ',') + "]")
    Start-Sleep -Milliseconds 1000
    Shot 'vkeys_out.png'
    L 'END'
  }

  { $Mode -like 'vtxt:*' } {
    $txt = ($Mode -split ':', 2)[1]
    $h = Win
    if ($h -eq 0) { L 'no window'; L 'END'; break }
    L ('focus=' + [UI3]::ActivateHandle([IntPtr]$h))
    Start-Sleep -Milliseconds 600
    L ('vtyped=' + [UI3]::VkType($txt))
    Start-Sleep -Milliseconds 900
    Shot 'vtxt_out.png'
    L 'END'
  }

  'fill' {
    if (-not (NewClient)) { L 'END'; break }
    if (-not (Focus)) { Shot 'f_nofocus.png'; L 'END'; break }
    Creds
    Shot 'f0.png'
    [UI3]::ClickVD(678, 424, 90)
    Start-Sleep -Milliseconds 2500
    Shot 'f1.png'
    [UI3]::ClickVD(674, 250, 90)
    Start-Sleep -Milliseconds 800
    L ('date_typed=' + [UI3]::TypeScanUni('01/01/1995'))
    Start-Sleep -Milliseconds 800
    Shot 'f2.png'
    [UI3]::ClickVD(674, 318, 90)
    Start-Sleep -Milliseconds 700
    L ('user_typed=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_user.txt')))
    Start-Sleep -Milliseconds 700
    Shot 'f3.png'
    [UI3]::ClickVD(674, 394, 90)
    Start-Sleep -Milliseconds 700
    L ('pass_typed=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_pass.txt')))
    Start-Sleep -Milliseconds 700
    Shot 'f4.png'
    L 'END'
  }

  'click' {
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(676, 588, 90)
    Start-Sleep -Seconds 6
    Shot 'f5.png'
    Verify
    L 'END'
  }

  'pad' {
    if (-not (Focus)) { L 'END'; break }
    if (-not (Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue)) {
      Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
      Start-Sleep -Seconds 10
    }
    L ('pad_listen=' + [bool](Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue))
    . 'C:\px-signup\padcmd.ps1'
    L ('pad=' + ((Pad A) -join ' '))
    Start-Sleep -Seconds 6
    Shot 'f6.png'
    Verify
    L 'END'
  }

  'bday2' {
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(842, 316, 90)
    Start-Sleep -Milliseconds 1500
    Shot 'g1.png'
    [UI3]::ClickVD(676, 552, 90)
    Start-Sleep -Milliseconds 1800
    Shot 'g2.png'
    L 'END'
  }

  'bday3' {
    if (-not (Focus)) { L 'END'; break }
    [WHL]::Wheel(842, 406, -8)
    Start-Sleep -Milliseconds 1200
    Shot 'g3.png'
    L 'END'
  }

  'confirm' {
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(676, 552, 90)
    Start-Sleep -Milliseconds 2000
    Shot 'g4.png'
    L 'END'
  }

  'bday4' {
    if (-not (Focus)) { L 'END'; break }
    [WHL]::Wheel(842, 406, 12)
    Start-Sleep -Milliseconds 1500
    Shot 'g5.png'
    L 'END'
  }

  'enter' {
    if (-not (Focus)) { L 'END'; break }
    L ('ret=' + [UI3]::ScanKey(0x0D))
    Start-Sleep -Milliseconds 2500
    Shot 'g6.png'
    L 'END'
  }

  'bday5' {
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(674, 258, 90)
    Start-Sleep -Milliseconds 1800
    [WHL]::Wheel(842, 406, 12)
    Start-Sleep -Milliseconds 2500
    Shot 'h1.png'
    [UI3]::ClickVD(842, 406, 90)
    Start-Sleep -Milliseconds 1200
    [UI3]::ClickVD(842, 406, 90)
    Start-Sleep -Milliseconds 2000
    Shot 'h2.png'
    L 'END'
  }

  'padwheel' {
    if (-not (Focus)) { L 'END'; break }
    . 'C:\px-signup\padcmd.ps1'
    if (-not (Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue)) {
      Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
      Start-Sleep -Seconds 10
    }
    [UI3]::ClickVD(674, 258, 90)
    Start-Sleep -Milliseconds 2500
    Shot 'w1.png'
    L ('d1=' + ((Pad DOWN1) -join ' '))
    Start-Sleep -Milliseconds 1500
    Shot 'w2.png'
    L ('l1=' + ((Pad LEFT1) -join ' '))
    Start-Sleep -Milliseconds 1500
    Shot 'w3.png'
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2000
    Shot 'w4.png'
    L 'END'
  }

  'padwheel2' {
    if (-not (Focus)) { L 'END'; break }
    . 'C:\px-signup\padcmd.ps1'
    L ('d=' + ((Pad DOWN12) -join ' '))
    Start-Sleep -Milliseconds 2000
    Shot 'x1.png'
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'x2.png'
    L 'END'
  }

  'nopad' {
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Start-Sleep -Seconds 3
    L ('pad_listen=' + [bool](Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue))
    L ('pads=' + @(Get-PnpDevice -Class XnaComposite -ErrorAction SilentlyContinue | Where-Object Status -eq 'OK').Count)
    L 'END'
  }

  'fill2' {
    if (-not (Focus)) { L 'END'; break }
    Creds
    [UI3]::ClickVD(674, 318, 90)
    Start-Sleep -Milliseconds 800
    L ('user_typed=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_user.txt')))
    Start-Sleep -Milliseconds 600
    [UI3]::ClickVD(674, 394, 90)
    Start-Sleep -Milliseconds 800
    L ('pass_typed=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_pass.txt')))
    Start-Sleep -Milliseconds 900
    Shot 'k1.png'
    L 'END'
  }

  'cycle' {
    # phase 0: no pad, fresh client
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Start-Sleep -Seconds 2
    if (-not (NewClient)) { L 'END'; break }
    if (-not (Focus)) { Shot 'c_nofocus.png'; L 'END'; break }
    Creds
    # phase 1: open modal, type
    [UI3]::ClickVD(678, 424, 90)
    Start-Sleep -Milliseconds 2500
    Shot 'c1.png'
    [UI3]::ClickVD(674, 320, 90)
    Start-Sleep -Milliseconds 700
    L ('user_typed=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_user.txt')))
    Start-Sleep -Milliseconds 500
    [UI3]::ClickVD(674, 396, 90)
    Start-Sleep -Milliseconds 700
    L ('pass_typed=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_pass.txt')))
    Start-Sleep -Milliseconds 700
    Shot 'c2.png'
    # phase 2: attach pad
    Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
    Start-Sleep -Seconds 10
    [void](Focus)
    Shot 'c3.png'
    # phase 3: date wheel -> valid year -> A commits
    [UI3]::ClickVD(674, 258, 90)
    Start-Sleep -Milliseconds 2000
    [WHL]::Wheel(842, 406, 14)
    Start-Sleep -Milliseconds 3000
    Shot 'c4.png'
    . 'C:\px-signup\padcmd.ps1'
    L ('dateA=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'c5.png'
    # phase 4: submit
    L ('subA=' + ((Pad A) -join ' '))
    Start-Sleep -Seconds 7
    Shot 'c6.png'
    Verify
    L 'END'
  }

  'padreclaim' {
    if (-not (Focus)) { L 'END'; break }
    . 'C:\px-signup\padcmd.ps1'
    L ('d=' + ((Pad DOWN1) -join ' '))
    Start-Sleep -Milliseconds 900
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2200
    Shot 'y1.png'
    L 'END'
  }

  'kbdwheel' {
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Start-Sleep -Seconds 3
    if (-not (NewClient)) { L 'END'; break }
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(678, 424, 90)
    Start-Sleep -Milliseconds 2500
    [UI3]::ClickVD(674, 250, 90)
    Start-Sleep -Milliseconds 2200
    Shot 'z0.png'
    for ($i = 0; $i -lt 14; $i++) {
      [UI3]::ScanKey(0x28, $true, $false)
      [UI3]::ScanKey(0x28, $false, $false)
      Start-Sleep -Milliseconds 100
    }
    Start-Sleep -Milliseconds 800
    Shot 'z1.png'
    [UI3]::ScanKey(0x0D, $true, $false)
    [UI3]::ScanKey(0x0D, $false, $false)
    Start-Sleep -Milliseconds 2000
    Shot 'z2.png'
    L 'END'
  }

  'fix1' {
    if (-not (Focus)) { L 'END'; break }
    . 'C:\px-signup\padcmd.ps1'
    if (-not (Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue)) {
      Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
      Start-Sleep -Seconds 10
    }
    [UI3]::ClickVD(674, 258, 90)
    Start-Sleep -Milliseconds 2500
    Shot 'fix0.png'
    [WHL]::Wheel(842, 406, 14)
    Start-Sleep -Milliseconds 3000
    [UI3]::AbsMoveVD(200, 900)
    Start-Sleep -Milliseconds 900
    Shot 'fix0b.png'
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'fix1.png'
    L 'END'
  }

  'kbd2' {
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Start-Sleep -Seconds 3
    if (-not (NewClient)) { L 'END'; break }
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(678, 424, 90)
    Start-Sleep -Milliseconds 3000
    Shot 'z0a.png'
    [UI3]::ClickVD(700, 258, 90)
    Start-Sleep -Milliseconds 2500
    Shot 'z0.png'
    for ($i = 0; $i -lt 3; $i++) {
      [UI3]::ScanKey(0x28, $true, $false)
      [UI3]::ScanKey(0x28, $false, $false)
      Start-Sleep -Milliseconds 300
    }
    Start-Sleep -Milliseconds 900
    Shot 'z1.png'
    [UI3]::ScanKey(0x0D, $true, $false)
    [UI3]::ScanKey(0x0D, $false, $false)
    Start-Sleep -Milliseconds 2000
    Shot 'z2.png'
    L 'END'
  }

  'prep2' {
    Get-Process msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -match 'Terms|Roblox' } | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    Start-Sleep -Seconds 2
    $h = Win
    L "hwnd=$h"
    if ($h -ne 0) {
      L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
      Start-Sleep -Milliseconds 800
      L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    }
    Start-Sleep -Seconds 1
    [void](Focus)
    Shot 'p2.png'
    L 'END'
  }

  'fresh' {
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Get-Process msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -match 'Terms|Roblox' } | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    Start-Sleep -Seconds 3
    if (-not (NewClient)) { L 'END'; break }
    $h = Win
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Milliseconds 700
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Seconds 1
    [void](Focus)
    Shot 'fr.png'
    L 'END'
  }

  'open2' {
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(678, 424, 90)
    Start-Sleep -Milliseconds 2500
    Shot 'o1.png'
    L 'END'
  }

  'open3' {
    if (-not (Focus)) { L 'END'; break }
    Start-Sleep -Milliseconds 1200
    [UI3]::ClickVD(676, 426, 250)
    Start-Sleep -Milliseconds 3000
    Shot 'o2.png'
    L 'END'
  }

  'datetype' {
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(650, 248, 150)
    Start-Sleep -Milliseconds 1500
    Shot 'd0.png'
    L ('t=' + [UI3]::TypeScanUni('01/01/1995'))
    Start-Sleep -Milliseconds 1200
    Shot 'd1.png'
    L 'END'
  }

  'dt2' {
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 1300
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 2200
    Shot 'd2.png'
    L 'END'
  }

  'bdayok' {
    if (-not (Focus)) { L 'END'; break }
    [WHL]::Wheel(842, 398, 14)
    Start-Sleep -Milliseconds 2600
    [UI3]::AbsMoveVD(320, 720)
    Start-Sleep -Milliseconds 500
    Shot 'e1.png'
    [UI3]::ClickVD(676, 542, 120)
    Start-Sleep -Milliseconds 2200
    Shot 'e2.png'
    L 'END'
  }

  'uia' {
    Add-Type -AssemblyName UIAutomationClient
    Add-Type -AssemblyName UIAutomationTypes
    $h = Win
    L "hwnd=$h"
    try {
      $root = [System.Windows.Automation.AutomationElement]::FromHandle([IntPtr]$h)
      Start-Sleep -Milliseconds 1500
      $all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
      L ('nodes=' + $all.Count)
      $n = 0
      foreach ($e in $all) {
        $nm = $e.Current.Name
        if ($nm -and $nm.Trim().Length -gt 0) {
          L ('UIA [' + $e.Current.ControlType.ProgrammaticName + '] ' + $nm)
          $n++
          if ($n -ge 70) { break }
        }
      }
    } catch { L ('uia_err ' + $_.Exception.Message) }
    L 'END'
  }

  'try1' {
    if (-not (Focus)) { L 'END'; break }
    Creds
    [UI3]::ClickVD(442, 250, 120)
    Start-Sleep -Milliseconds 1500
    Shot 't1.png'
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 1200
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 2200
    Shot 't2.png'
    [UI3]::ClickVD(676, 542, 120)
    Start-Sleep -Milliseconds 2200
    Shot 't3.png'
    [UI3]::ClickVD(676, 320, 120)
    Start-Sleep -Milliseconds 700
    L ('u=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_user.txt')))
    Start-Sleep -Milliseconds 500
    [UI3]::ClickVD(676, 398, 120)
    Start-Sleep -Milliseconds 700
    L ('p=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_pass.txt')))
    Start-Sleep -Milliseconds 800
    Shot 't4.png'
    if (-not (Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue)) {
      Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
      Start-Sleep -Seconds 10
    }
    . 'C:\px-signup\padcmd.ps1'
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Seconds 7
    Shot 't5.png'
    Verify
    L 'END'
  }

  'try2' {
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Get-Process msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -match 'Terms|Roblox' } | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    Start-Sleep -Seconds 3
    if (-not (NewClient)) { L 'END'; break }
    $h = Win
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Milliseconds 700
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Seconds 1
    if (-not (Focus)) { L 'END'; break }
    Creds
    [UI3]::ClickVD(676, 426, 250)
    Start-Sleep -Milliseconds 3000
    Shot 'u0.png'
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 1200
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 2500
    Shot 'u1.png'
    [UI3]::ClickVD(676, 542, 120)
    Start-Sleep -Milliseconds 2200
    Shot 'u2.png'
    [UI3]::ClickVD(676, 320, 120)
    Start-Sleep -Milliseconds 1400
    L ('caret_user=' + [UI3]::HasCaret('WINDOWSCLIENT'))
    L ('u=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_user.txt')))
    Start-Sleep -Milliseconds 900
    Shot 'u3.png'
    [UI3]::ClickVD(676, 398, 120)
    Start-Sleep -Milliseconds 1400
    L ('caret_pass=' + [UI3]::HasCaret('WINDOWSCLIENT'))
    L ('p=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_pass.txt')))
    Start-Sleep -Milliseconds 900
    Shot 'u4.png'
    if (-not (Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue)) {
      Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
      Start-Sleep -Seconds 10
    }
    . 'C:\px-signup\padcmd.ps1'
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Seconds 8
    Shot 'u5.png'
    Verify
    L 'END'
  }

  'try3' {
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Get-Process msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -match 'Terms|Roblox' } | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    Start-Sleep -Seconds 3
    if (-not (NewClient)) { L 'END'; break }
    $h = Win
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Milliseconds 700
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Seconds 1
    if (-not (Focus)) { L 'END'; break }
    Creds
    [UI3]::ClickVD(676, 426, 250)
    Start-Sleep -Milliseconds 3000
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 1200
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 2500
    [UI3]::ClickVD(676, 542, 120)
    Start-Sleep -Milliseconds 2200
    Shot 'v0.png'
    [UI3]::ClickVD(676, 320, 150)
    Start-Sleep -Milliseconds 1000
    [UI3]::ClickVD(676, 320, 150)
    Start-Sleep -Milliseconds 1200
    L ('u=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_user.txt')))
    Start-Sleep -Milliseconds 900
    Shot 'v1.png'
    [UI3]::ScanKey(0x09, $true, $false)
    [UI3]::ScanKey(0x09, $false, $false)
    Start-Sleep -Milliseconds 900
    L ('p=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_pass.txt')))
    Start-Sleep -Milliseconds 900
    Shot 'v2.png'
    [UI3]::ClickVD(676, 588, 250)
    Start-Sleep -Seconds 8
    Shot 'v3.png'
    Verify
    L 'END'
  }

  'try4' {
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Get-Process msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -match 'Terms|Roblox' } | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    Start-Sleep -Seconds 3
    if (-not (NewClient)) { L 'END'; break }
    $h = Win
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Milliseconds 700
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Seconds 1
    if (-not (Focus)) { L 'END'; break }
    Creds
    [UI3]::ClickVD(676, 426, 300)
    Start-Sleep -Milliseconds 3000
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 1200
    [UI3]::ClickVD(676, 248, 120)
    Start-Sleep -Milliseconds 2500
    [UI3]::ClickVD(676, 542, 300)
    Start-Sleep -Milliseconds 2200
    Shot 'w0.png'
    [UI3]::ClickVD(676, 320, 300)
    Start-Sleep -Milliseconds 1200
    L ('u=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_user.txt')))
    Start-Sleep -Milliseconds 1200
    Shot 'w1.png'
    [UI3]::ClickVD(676, 398, 300)
    Start-Sleep -Milliseconds 1200
    L ('p=' + [UI3]::TypeScanUni((Get-Content 'C:\px-signup\pc_pass.txt')))
    Start-Sleep -Milliseconds 1200
    Shot 'w2.png'
    [UI3]::ClickVD(676, 588, 300)
    Start-Sleep -Seconds 8
    Shot 'w3.png'
    Verify
    L 'END'
  }

  'osk' {
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Get-Process msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -match 'Terms|Roblox' } | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    Start-Sleep -Seconds 3
    if (-not (NewClient)) { L 'END'; break }
    $h = Win
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Milliseconds 700
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Seconds 1
    Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
    Start-Sleep -Seconds 10
    if (-not (Focus)) { L 'END'; break }
    [UI3]::ClickVD(676, 426, 300)
    Start-Sleep -Milliseconds 3000
    Shot 'o0.png'
    [UI3]::ClickVD(676, 398, 300)
    Start-Sleep -Milliseconds 1200
    . 'C:\px-signup\padcmd.ps1'
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'o1.png'
    L ('x=' + ((Pad X) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'o2.png'
    L 'END'
  }

  'gp1' {
    $c = Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
    schtasks /end /tn px_vg5 2>$null | Out-Null
    Get-Process msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -match 'Terms|Roblox' } | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    Start-Sleep -Seconds 3
    Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
    Start-Sleep -Seconds 9
    L ('pad_listen=' + [bool](Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue))
    if (-not (NewClient)) { L 'END'; break }
    $h = Win
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Milliseconds 700
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Seconds 1
    if (-not (Focus)) { L 'END'; break }
    . 'C:\px-signup\padcmd.ps1'
    Shot 'gp0.png'
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'gp1.png'
    [void](Pad DOWN1); Start-Sleep -Milliseconds 900
    [void](Pad DOWN1); Start-Sleep -Milliseconds 900
    Shot 'gp2.png'
    L ('a2=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'gp3.png'
    L 'END'
  }

  'gpx' {
    if (-not (Focus)) { L 'END'; break }
    . 'C:\px-signup\padcmd.ps1'
    L ('x=' + ((Pad X) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'gx1.png'
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'gx2.png'
    L 'END'
  }

  'gp3' {
    if (-not (Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue)) {
      Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
      Start-Sleep -Seconds 10
    }
    if (-not (NewClient)) { L 'END'; break }
    $h = Win
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Milliseconds 700
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Seconds 1
    if (-not (Focus)) { L 'END'; break }
    . 'C:\px-signup\padcmd.ps1'
    Shot 'h0.png'
    L ('a=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'h1.png'
    L ('d1=' + ((Pad DOWN1) -join ' '))
    Start-Sleep -Milliseconds 900
    L ('d2=' + ((Pad DOWN1) -join ' '))
    Start-Sleep -Milliseconds 1000
    Shot 'h2.png'
    L ('a2=' + ((Pad A) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'h3.png'
    L 'END'
  }

  'scantest' {
    if (-not (Focus)) { L 'END'; break }
    L ('scan=' + [UI3]::TypeScan('abcdefgh'))
    Start-Sleep -Milliseconds 1200
    Shot 's1.png'
    L ('uni=' + [UI3]::TypeScanUni('ijklmnop'))
    Start-Sleep -Milliseconds 1200
    Shot 's2.png'
    L 'END'
  }

  'padX' {
    if (-not (Focus)) { L 'END'; break }
    . 'C:\px-signup\padcmd.ps1'
    L ('x=' + ((Pad X) -join ' '))
    Start-Sleep -Milliseconds 2500
    Shot 'px1.png'
    L 'END'
  }

  'shot' {
    if (Focus) { Shot 'f_now.png' }
    L 'END'
  }
}
