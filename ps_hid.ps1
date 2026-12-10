$out = 'C:\px-signup\hid.txt'
$lines = @()
$lines += "--- HID / game controller devices ---"
$devs = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object {
    $_.Class -in @('HIDClass', 'XnaComposite', 'XBOXComposite', 'Media') -or $_.FriendlyName -match 'game|controller|joystick|xbox|pad'
}
foreach ($d in $devs) {
    $lines += ("  " + $d.Status + " | " + $d.Class + " | " + $d.FriendlyName + " | " + $d.InstanceId)
}
$lines += "--- raw input device count (user32) ---"
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class RID {
  [StructLayout(LayoutKind.Sequential)]
  public struct RAWINPUTDEVICELIST { public IntPtr hDevice; public uint dwType; }
  [DllImport("user32.dll")]
  public static extern uint GetRawInputDeviceList(IntPtr pRawInputDeviceList, ref uint puiNumDevices, uint cbSize);
}
"@
$n = 0
$sz = [uint32][System.Runtime.InteropServices.Marshal]::SizeOf([type][RID+RAWINPUTDEVICELIST])
$cnt = [RID]::GetRawInputDeviceList([IntPtr]::Zero, [ref]$n, $sz)
$lines += "count=" + $cnt
$buf = [System.Runtime.InteropServices.Marshal]::AllocHGlobal([int]($sz * $cnt))
$got = [RID]::GetRawInputDeviceList($buf, [ref]$cnt, $sz)
for ($i = 0; $i -lt $got; $i++) {
    $p = [IntPtr]::Add($buf, [int]($sz * $i))
    $d = [System.Runtime.InteropServices.Marshal]::PtrToStructure($p, [type][RID+RAWINPUTDEVICELIST])
    $t = switch ($d.dwType) { 0 { 'mouse' } 1 { 'keyboard' } 2 { 'hid' } default { 'other' } }
    $lines += "  dev=" + $d.hDevice + " type=" + $t
}
[System.Runtime.InteropServices.Marshal]::FreeHGlobal($buf)
$lines | Out-File $out -Encoding utf8
