param([string]$Mode = 'prepare')

$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -Path 'C:\px-signup\wheel.dll'
Add-Type -Path 'C:\px-signup\wctl.dll'

$Log = 'C:\px-signup\pxcycle.log'
function L([string]$m) { ("{0} [{1}] {2}" -f (Get-Date -Format 'HH:mm:ss'), $Mode, $m) | Add-Content -Path $Log -Encoding UTF8 }

function Shot([string]$name) {
  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save("C:\px-signup\$name")
  $g.Dispose(); $b.Dispose()
  L "shot=$name"
}

function Focus {
  [void][UI3]::DpiAware()
  for ($i = 0; $i -lt 6; $i++) {
    $ok = [UI3]::Activate('WINDOWSCLIENT')
    if ($ok) { Start-Sleep -Milliseconds 600; L "fg=True"; return $true }
    Start-Sleep -Milliseconds 700
  }
  L 'fg=False'
  return $false
}

function WaitWin([int]$secs = 60) {
  for ($i = 0; $i -lt $secs; $i += 2) {
    $h = [UI3]::FindWindowByClass('WINDOWSCLIENT')
    if ($h -ne 0) { return $h }
    Start-Sleep -Seconds 2
  }
  return 0
}

switch ($Mode) {

  'prepare' {
    L 'prepare start'
    taskkill /f /im RobloxPlayerBeta.exe 2>$null | Out-Null
    Start-Sleep -Seconds 3
    Remove-Item "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat" -Force -ErrorAction SilentlyContinue
    Start-Process 'wscript.exe' -ArgumentList 'C:\px-signup\rbx_launch.vbs' -WindowStyle Hidden
    $h = WaitWin 90
    L "hwnd=$h"
    if ($h -eq 0) { Shot 'pc_fail.png'; break }
    L ([WCTL]::RestoreSize([IntPtr]$h, 40, 30, 1280, 860))
    Start-Sleep -Seconds 2
    [void](Focus)
    Shot 'pc_ready.png'
  }

  'open' {
    if (-not (Focus)) { break }
    [UI3]::ClickVD(674, 432, 90)
    Start-Sleep -Milliseconds 3000
    Shot 'pc_open.png'
  }

  'bday' {
    if (-not (Focus)) { break }
    [UI3]::ClickVD(674, 248, 90)
    Start-Sleep -Milliseconds 1800
    Shot 'pc_bday0.png'
    [WHL]::Wheel(844, 400, -30)
    Start-Sleep -Milliseconds 1200
    [UI3]::ClickVD(844, 400, 90)
    Start-Sleep -Milliseconds 1800
    Shot 'pc_bday1.png'
  }

  'user' {
    $u = 'duy' + -join ((97..122) | Get-Random -Count 7 | ForEach-Object { [char]$_ })
    Set-Content -Path 'C:\px-signup\pc_user.txt' -Value $u -Encoding ASCII
    if (-not (Focus)) { break }
    [UI3]::ClickVD(674, 320, 90)
    Start-Sleep -Milliseconds 900
    L ("user=" + $u + " typed=" + [UI3]::TypeScanUni($u))
    Start-Sleep -Milliseconds 1200
    Shot 'pc_user.png'
  }

  'pass' {
    $p = -join ((1..18) | ForEach-Object { 'abcdefghijkmnpqrstuvwxyzACDEFGHJKLMNPQRSTUVWXYZ23456789#@$%'[(Get-Random -Maximum 55)] })
    Set-Content -Path 'C:\px-signup\pc_pass.txt' -Value $p -Encoding ASCII
    if (-not (Focus)) { break }
    [UI3]::ClickVD(674, 392, 90)
    Start-Sleep -Milliseconds 900
    L ("pass_typed=" + [UI3]::TypeScanUni($p))
    Start-Sleep -Milliseconds 1200
    Shot 'pc_pass.png'
  }

  'submit' {
    if (-not (Focus)) { break }
    if (-not (Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue)) {
      Start-Process 'schtasks.exe' -ArgumentList '/run /tn px_vg5' -WindowStyle Hidden
      Start-Sleep -Seconds 8
    }
    L ('pad_listen=' + [bool](Get-NetTCPConnection -LocalPort 9999 -State Listen -ErrorAction SilentlyContinue))
    . 'C:\px-signup\padcmd.ps1'
    $r = Pad A
    L ("pad=" + ($r -join ' '))
    Start-Sleep -Seconds 8
    Shot 'pc_submit.png'
    $u = (Get-Content 'C:\px-signup\pc_user.txt' -ErrorAction SilentlyContinue)
    if ($u) {
      $body = @{ usernames = @($u); excludeBannedUsers = $true } | ConvertTo-Json
      try {
        $res = Invoke-RestMethod -Uri 'https://users.roblox.com/v1/usernames/users' -Method Post -Body $body -ContentType 'application/json' -Proxy 'http://127.0.0.1:8898' -TimeoutSec 40
        if ($res.data -and $res.data.Count -gt 0) {
          L ("VERIFIED user=$u id=" + $res.data[0].id)
          ("{0}:{1}" -f $u, (Get-Content 'C:\px-signup\pc_pass.txt')) | Add-Content -Path 'C:\px-signup\created_route.txt' -Encoding UTF8
        } else { L "NOT_FOUND user=$u" }
      } catch { L ("verify_error " + $_.Exception.Message) }
    }
  }
}
