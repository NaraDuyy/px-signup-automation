$vm = 'C:\Program Files\ldplayer9box\VBoxManage.exe'
$tests = @(
    @{ name = 'default'; home = '' },
    @{ name = 'ldroot';  home = 'C:\LDPlayer\LDPlayer9' },
    @{ name = 'vms';     home = 'C:\LDPlayer\LDPlayer9\vms' },
    @{ name = 'prog';    home = 'C:\Program Files\ldplayer9box' }
)
foreach ($t in $tests) {
    if ($t.home) { $env:VBOX_USER_HOME = $t.home } else { Remove-Item Env:VBOX_USER_HOME -ErrorAction SilentlyContinue }
    "=== $($t.name) home=$($t.home) ==="
    $out = & $vm list vms 2>&1
    ("  " + (($out | Select-Object -First 6) -join ' / '))
}
Remove-Item Env:VBOX_USER_HOME -ErrorAction SilentlyContinue
