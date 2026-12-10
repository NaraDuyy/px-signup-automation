$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\compile4.txt'
$lines = @()
Remove-Item 'C:\px-signup\ui3.dll' -Force
try {
    Add-Type -Path 'C:\px-signup\ui3.cs' -OutputAssembly 'C:\px-signup\ui3.dll' -OutputType Library -ErrorAction Stop
    $lines += "compiled=" + (Test-Path 'C:\px-signup\ui3.dll')
    $lines += "size=" + (Get-Item 'C:\px-signup\ui3.dll').Length
    $asm = [Reflection.Assembly]::LoadFrom('C:\px-signup\ui3.dll')
    $t = $asm.GetType('UI3')
    $lines += "rectof=" + ($null -ne $t.GetMethod('RectOf'))
    $lines += "typescan=" + ($null -ne $t.GetMethod('TypeScan'))
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
