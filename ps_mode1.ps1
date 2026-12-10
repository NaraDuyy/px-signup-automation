$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  [UI3]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\mode1.txt'
$lines = @()
$inst = 'USB\VID_045E&PID_028E\01'
try {
    $lines += "dpi=" + [UI3]::DpiAware()
    $lines += "admin=" + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; $lines += "killed_srv=" + $_.ProcessId }
    Disable-PnpDevice -InstanceId $inst -Confirm:$false -ErrorAction Stop
    $lines += "disabled"
    Start-Sleep -Seconds 7
    $lines += "status=" + (Get-PnpDevice -InstanceId $inst).Status
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI3]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 900
    [UI3]::ClickVD(900, 290, 90)
    Start-Sleep -Milliseconds 700
    $lines += "chars=" + [UI3]::TypeScan('Zed42')
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\M1.png'
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
