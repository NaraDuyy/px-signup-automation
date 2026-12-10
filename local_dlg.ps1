Add-Type @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class Dlg {
  public delegate bool EnumProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc cb, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);

  public static List<string> Kids(IntPtr parent) {
    List<string> res = new List<string>();
    EnumChildWindows(parent, delegate(IntPtr h, IntPtr p) {
      if (!IsWindowVisible(h)) return true;
      StringBuilder c = new StringBuilder(128); GetClassName(h, c, 128);
      StringBuilder t = new StringBuilder(256); GetWindowText(h, t, 256);
      res.Add(h.ToString() + "|" + c.ToString() + "|" + GetDlgCtrlID(h) + "|" + t.ToString());
      return true;
    }, IntPtr.Zero);
    return res;
  }
  public static string ClickButton(IntPtr parent, string text) {
    string hit = "none";
    EnumChildWindows(parent, delegate(IntPtr h, IntPtr p) {
      if (!IsWindowVisible(h)) return true;
      StringBuilder c = new StringBuilder(128); GetClassName(h, c, 128);
      StringBuilder t = new StringBuilder(256); GetWindowText(h, t, 256);
      if (c.ToString() == "Button" && t.ToString().StartsWith(text)) { SendMessage(h, 0x00F5, IntPtr.Zero, IntPtr.Zero); hit = t.ToString(); return false; }
      return true;
    }, IntPtr.Zero);
    return hit;
  }
}
'@
$dlg = [Dlg]::FindWindow('TSC_POPUP_PARENT_WNDCLASS', $null)
"dlg=$dlg"
[Dlg]::Kids($dlg) | ForEach-Object { $_ }
"click=" + [Dlg]::ClickButton($dlg, 'Connect')
Start-Sleep -Milliseconds 800
"still=" + [Dlg]::FindWindow('TSC_POPUP_PARENT_WNDCLASS', $null)
