$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
foreach ($n in 5..9) {
  $name = 'leidian' + $n
  & $lc copy --name $name --from 3 | Out-File C:\px-signup\clone5.txt -Append -Encoding ascii
  'copied ' + $name | Out-File C:\px-signup\clone5.txt -Append -Encoding ascii
}
(& $lc list2) | Out-File C:\px-signup\clone5.txt -Append -Encoding ascii
'done' | Out-File C:\px-signup\clone5.txt -Append -Encoding ascii
