$v2 = 'C:\LDPlayer\LDPlayer9\vms\leidian2\leidian.vbox'
$v20 = 'C:\LDPlayer\LDPlayer9\vms\leidian20\leidian.vbox'
$v30 = 'C:\LDPlayer\LDPlayer9\vms\leidian30\leidian.vbox'
foreach ($p in @($v2, $v20, $v30)) {
    '' + (Split-Path (Split-Path $p -Parent) -Leaf) + ':'
    if (Test-Path $p) {
        $x = Get-Content $p -Raw
        foreach ($m in [regex]::Matches($x, '<(Display|VRAM|VideoMode|Screen|Framebuffer)[^>]*/?>')) { $m.Value }
        '  size=' + (Get-Item $p).Length
    } else { '  missing' }
}
