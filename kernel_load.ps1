$c = Get-Counter @('\Processor(_Total)\% Processor Time',
                   '\Processor(_Total)\% DPC Time',
                   '\Processor(_Total)\% Interrupt Time',
                   '\Processor(_Total)\% Privileged Time',
                   '\Processor(_Total)\% User Time') -SampleInterval 2 -MaxSamples 3
$names = @('cpu','dpc','interrupt','privileged','user')
$i = 0
foreach ($n in $names) {
    $vals = $c[$i].CounterSamples | ForEach-Object { [int]$_.CookedValue }
    "$n=" + [int](($vals | Measure-Object -Average).Average)
    $i++
}
