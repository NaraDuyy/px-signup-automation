foreach ($i in 2, 3, 12, 13, 19, 21, 29) {
    $v = "C:\LDPlayer\LDPlayer9\vms\leidian$i\leidian.vbox"
    if (Test-Path $v) {
        $line = (Select-String -Path $v -Pattern 'system\.vmdk' | Select-Object -First 1)
        if ($line) { "idx$i HAS " + $line.Line.Trim() } else { "idx$i MISSING" }
    } else { "idx$i no vbox" }
}
