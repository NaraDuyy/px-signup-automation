Add-Type @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public class VBWin {
  public delegate bool EnumProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc cb, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);

  public static string Txt(IntPtr h) { StringBuilder s = new StringBuilder(512); GetWindowText(h, s, 512); return s.ToString(); }
  public static string Cls(IntPtr h) { StringBuilder s = new StringBuilder(256); GetClassName(h, s, 256); return s.ToString(); }

  public static IntPtr Find(string title) {
    IntPtr found = IntPtr.Zero;
    EnumWindows(delegate(IntPtr h, IntPtr p) {
      if (IsWindowVisible(h) && Txt(h) == title) { found = h; return false; }
      return true;
    }, IntPtr.Zero);
    return found;
  }

  public static int ClickButtons(IntPtr dlg, string[] names) {
    int n = 0;
    EnumChildWindows(dlg, delegate(IntPtr c, IntPtr p) {
      string t = Txt(c);
      foreach (string want in names) {
        if (t.Replace("&", "") == want) { SendMessage(c, 0x00F5, IntPtr.Zero, IntPtr.Zero); n++; }
      }
      return true;
    }, IntPtr.Zero);
    return n;
  }

  public static void Esc(IntPtr h) {
    SetForegroundWindow(h);
    PostMessage(h, 0x0100, (IntPtr)0x1B, IntPtr.Zero);
    PostMessage(h, 0x0101, (IntPtr)0x1B, IntPtr.Zero);
  }
}
'@
$dlg = [VBWin]::Find("VirtualBox - Question")
"dialog_hwnd=$dlg"
if ($dlg -ne [IntPtr]::Zero) {
  "buttons_clicked=" + [VBWin]::ClickButtons($dlg, @("Cancel", "Delete", "No", "OK"))
  Start-Sleep -Milliseconds 800
  $still = [VBWin]::Find("VirtualBox - Question")
  "still_there=$still"
  if ($still -ne [IntPtr]::Zero) { [VBWin]::Esc($still); Start-Sleep -Milliseconds 600; "after_esc=" + [VBWin]::Find("VirtualBox - Question") }
}
