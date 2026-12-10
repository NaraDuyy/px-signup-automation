Add-Type @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public class ErrDlg {
  public delegate bool EnumProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc cb, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
  public static string Cls(IntPtr h) { StringBuilder s = new StringBuilder(256); GetClassName(h, s, 256); return s.ToString(); }
  public static string Txt(IntPtr h) { StringBuilder s = new StringBuilder(512); GetWindowText(h, s, 512); return s.ToString(); }
  public static int Close() {
    int n = 0;
    EnumWindows(delegate(IntPtr h, IntPtr p) {
      if (IsWindowVisible(h) && Cls(h) == "#32770" && Txt(h) == "Error") {
        EnumChildWindows(h, delegate(IntPtr c, IntPtr q) {
          if (Cls(c) == "Button") { SendMessage(c, 0x00F5, IntPtr.Zero, IntPtr.Zero); return false; }
          return true;
        }, IntPtr.Zero);
        n++;
      }
      return true;
    }, IntPtr.Zero);
    return n;
  }
}
'@
"closed=" + [ErrDlg]::Close()
