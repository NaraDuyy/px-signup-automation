Add-Type @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public class Dlg5 {
  public delegate bool EnumProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc cb, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);

  public static IntPtr Dialog(uint pid) {
    IntPtr found = IntPtr.Zero;
    EnumWindows(delegate(IntPtr h, IntPtr p) {
      uint wpid; GetWindowThreadProcessId(h, out wpid);
      StringBuilder c = new StringBuilder(128); GetClassName(h, c, 128);
      if (wpid == pid && c.ToString() == "#32770" && IsWindowVisible(h)) { found = h; return false; }
      return true;
    }, IntPtr.Zero);
    return found;
  }
  public static string PressExact(IntPtr parent, string text) {
    string hit = "none";
    EnumChildWindows(parent, delegate(IntPtr h, IntPtr p) {
      StringBuilder c = new StringBuilder(128); GetClassName(h, c, 128);
      StringBuilder t = new StringBuilder(256); GetWindowText(h, t, 256);
      if (c.ToString() == "Button" && t.ToString() == text) { SendMessage(h, 0x00F5, IntPtr.Zero, IntPtr.Zero); hit = t.ToString(); return false; }
      return true;
    }, IntPtr.Zero);
    return hit;
  }
}
'@
$p = Get-Process mstsc -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $p) { "no mstsc"; exit }
$d = [Dlg5]::Dialog([uint32]$p.Id)
"dialog=$d"
"press=" + [Dlg5]::PressExact($d, 'Co&nnect')
Start-Sleep -Milliseconds 800
