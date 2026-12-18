# anrclear.ps1 - dismiss Android "System UI isn't responding" ANR dialogs on all 20 emulators (tap Wait 430,484)
$adb = 'C:\px-signup\platform-tools\adb.exe'
$hits = @()
for ($i = 0; $i -lt 20; $i++) {
  $s = '127.0.0.1:' + (5555 + 2 * $i)
  $f = (& $adb -P 5038 -s $s shell 'dumpsys window windows | grep mCurrentFocus' 2>&1 | Out-String)
  if ($f -match 'Application Not Responding') {
    & $adb -P 5038 -s $s shell input tap 430 484 | Out-Null
    $hits += $s.Split(':')[1]
    Start-Sleep -Milliseconds 500
  }
}
('ANR_CLEARED ' + ($hits -join ','))
