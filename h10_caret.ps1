$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -Path 'C:\px-signup\wctl.dll'

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

[void][UI3]::AbsMoveVD(674, 320)
Start-Sleep -Milliseconds 400
L ("cursor_after_absmove=" + [CUR]::Pos())

L ("caret_before=" + [UI3]::HasCaret('WINDOWSCLIENT'))
L ("caretinfo_before=" + [UI3]::CaretInfo('WINDOWSCLIENT'))

[UI3]::ClickVD(674, 320, 100)
Start-Sleep -Milliseconds 900
L ("caret_after_click=" + [UI3]::HasCaret('WINDOWSCLIENT'))
L ("caretinfo_after_click=" + [UI3]::CaretInfo('WINDOWSCLIENT'))

L ("typed=" + [UI3]::TypeScan('abc'))
Start-Sleep -Milliseconds 900
L ("caret_after_type=" + [UI3]::HasCaret('WINDOWSCLIENT'))
L ("caretinfo_after_type=" + [UI3]::CaretInfo('WINDOWSCLIENT'))

Add-Type -AssemblyName System.Drawing
$b = New-Object System.Drawing.Bitmap 1920, 1080
$g = [System.Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\shot24.png')
$g.Dispose(); $b.Dispose()

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\caret.txt' -Encoding UTF8
