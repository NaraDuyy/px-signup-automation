using System;
using System.Runtime.InteropServices;

public class WCTL
{
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L; public int T; public int R; public int B; }

    public static string RestoreSize(IntPtr h, int x, int y, int w, int hgt)
    {
        ShowWindow(h, 9);
        System.Threading.Thread.Sleep(500);
        SetWindowPos(h, IntPtr.Zero, x, y, w, hgt, 0x0004);
        System.Threading.Thread.Sleep(600);
        RECT r;
        GetWindowRect(h, out r);
        return "zoomed=" + IsZoomed(h) + " rect=" + r.L + "," + r.T + "," + r.R + "," + r.B;
    }
}

public class CUR
{
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X; public int Y; }
    [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
    public static string Pos() { POINT p; GetCursorPos(out p); return p.X + "," + p.Y; }
}
