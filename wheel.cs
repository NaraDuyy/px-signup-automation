using System;
using System.Runtime.InteropServices;

public class WHL
{
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint f, int dx, int dy, int data, IntPtr extra);

    public static void Wheel(int x, int y, int notches)
    {
        SetCursorPos(x, y);
        System.Threading.Thread.Sleep(250);
        int step = notches < 0 ? -120 : 120;
        int n = Math.Abs(notches);
        for (int i = 0; i < n; i++)
        {
            mouse_event(0x0800, 0, 0, step, IntPtr.Zero);
            System.Threading.Thread.Sleep(80);
        }
    }
}
