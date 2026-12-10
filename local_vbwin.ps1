Add-Type @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WinEnum {
  public delegate bool EnumProc(IntPtr h, IntPtr p);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public static List<string> List(string filter) {
    var outp = new List<string>();
    EnumWindows(delegate(IntPtr h, IntPtr p) {
      if (!IsWindowVisible(h)) return true;
      var t = new StringBuilder(512); GetWindowText(h, t, 512);
      var c = new StringBuilder(256); GetClassName(h, c, 256);
      if (t.Length > 0 && t.ToString().ToLower().Contains(filter)) {
        RECT r; GetWindowRect(h, out r);
        outp.Add(string.Format("{0}|{1}|{2},{3},{4},{5}", h, c, r.L, r.T, r.R, r.B) + "|" + t);
      }
      return true;
    }, IntPtr.Zero);
    return outp;
  }
}
'@
foreach ($w in [WinEnum]::List("rbx1")) { $w }
foreach ($w in [WinEnum]::List("virtualbox")) { $w }
