Add-Type @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class Dlg2 {
  public delegate bool EnumProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc cb, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);

  public static List<IntPtr> TopOf(uint pid) {
    List<IntPtr> res = new List<IntPtr>();
    EnumWindows(delegate(IntPtr h, IntPtr p) {
      uint wpid; GetWindowThreadProcessId(h, out wpid);
      if (wpid == pid && IsWindowVisible(h)) res.Add(h);
      return true;
    }, IntPtr.Zero);
    return res;
  }
  public static string Desc(IntPtr h) {
    StringBuilder c = new StringBuilder(128); GetClassName(h, c, 128);
    StringBuilder t = new StringBuilder(256); GetWindowText(h, t, 256);
    return h + "|" + c + "|" + t;
  }
  public static string ClickIn(IntPtr parent, string text) {
    string hit = "none";
    EnumChildWindows(parent, delegate(IntPtr h, IntPtr p) {
      StringBuilder c = new StringBuilder(128); GetClassName(h, c, 128);
      StringBuilder t = new StringBuilder(256); GetWindowText(h, t, 256);
      if (c.ToString() == "Button" && t.ToString().Contains(text)) { SendMessage(h, 0x00F5, IntPtr.Zero, IntPtr.Zero); hit = t.ToString(); return false; }
      return true;
    }, IntPtr.Zero);
    return hit;
  }
}
'@
$m = Get-Process mstsc -ErrorAction SilentlyContinue
if (-not $m) { "no mstsc"; exit }
foreach ($p in $m) {
  "proc=$($p.Id)"
  foreach ($h in [Dlg2]::TopOf([uint32]$p.Id)) { "  " + [Dlg2]::Desc($h) }
  foreach ($h in [Dlg2]::TopOf([uint32]$p.Id)) {
    $d = [Dlg2]::Desc($h)
    if ($d -like '*#32770*') { "  click=" + [Dlg2]::ClickIn($h, 'Connect') }
  }
}
Start-Sleep -Seconds 3
