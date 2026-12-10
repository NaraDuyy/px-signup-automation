using System;
using System.Text;
using System.Runtime.InteropServices;

public class UI
{
    public delegate bool EnumProc(IntPtr h, IntPtr l);

    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
    [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
    [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);

    [StructLayout(LayoutKind.Sequential)] public struct KEYBDINPUT { public ushort wVk; public ushort wScan; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
    [StructLayout(LayoutKind.Sequential)] public struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
    [StructLayout(LayoutKind.Sequential)] public struct HARDWAREINPUT { public uint uMsg; public ushort wParamL; public ushort wParamH; }
    [StructLayout(LayoutKind.Explicit)] public struct INPUTUNION { [FieldOffset(0)] public KEYBDINPUT ki; [FieldOffset(0)] public MOUSEINPUT mi; [FieldOffset(0)] public HARDWAREINPUT hi; }
    [StructLayout(LayoutKind.Sequential)] public struct INPUT { public uint type; public INPUTUNION u; }
    [DllImport("user32.dll")] public static extern uint SendInput(uint n, INPUT[] arr, int size);

    public static void AbsMove(int x, int y)
    {
        int sw = GetSystemMetrics(0), sh = GetSystemMetrics(1);
        INPUT[] a = new INPUT[1];
        a[0].type = 0;
        a[0].u.mi.dx = (int)((long)x * 65535 / (sw - 1));
        a[0].u.mi.dy = (int)((long)y * 65535 / (sh - 1));
        a[0].u.mi.dwFlags = 0x8001;
        SendInput(1, a, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void Btn(uint flags)
    {
        INPUT[] a = new INPUT[1];
        a[0].type = 0;
        a[0].u.mi.dwFlags = flags;
        SendInput(1, a, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void Click(int x, int y, int holdMs)
    {
        AbsMove(x, y);
        System.Threading.Thread.Sleep(380);
        Btn(0x0002);
        System.Threading.Thread.Sleep(holdMs);
        Btn(0x0004);
    }

    public static void UniChar(char ch)
    {
        INPUT[] a = new INPUT[2];
        a[0].type = 1; a[0].u.ki.wVk = 0; a[0].u.ki.wScan = (ushort)ch; a[0].u.ki.dwFlags = 0x0004;
        a[1].type = 1; a[1].u.ki.wVk = 0; a[1].u.ki.wScan = (ushort)ch; a[1].u.ki.dwFlags = 0x0006;
        SendInput(2, a, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void Key(byte vk)
    {
        INPUT[] a = new INPUT[2];
        a[0].type = 1; a[0].u.ki.wVk = vk; a[0].u.ki.dwFlags = 0;
        a[1].type = 1; a[1].u.ki.wVk = vk; a[1].u.ki.dwFlags = 2;
        SendInput(2, a, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void ShiftTab()
    {
        INPUT[] a = new INPUT[4];
        a[0].type = 1; a[0].u.ki.wVk = 0x10; a[0].u.ki.dwFlags = 0;
        a[1].type = 1; a[1].u.ki.wVk = 0x09; a[1].u.ki.dwFlags = 0;
        a[2].type = 1; a[2].u.ki.wVk = 0x09; a[2].u.ki.dwFlags = 2;
        a[3].type = 1; a[3].u.ki.wVk = 0x10; a[3].u.ki.dwFlags = 2;
        SendInput(4, a, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void CtrlA()
    {
        INPUT[] a = new INPUT[4];
        a[0].type = 1; a[0].u.ki.wVk = 0x11; a[0].u.ki.dwFlags = 0;
        a[1].type = 1; a[1].u.ki.wVk = 0x41; a[1].u.ki.dwFlags = 0;
        a[2].type = 1; a[2].u.ki.wVk = 0x41; a[2].u.ki.dwFlags = 2;
        a[3].type = 1; a[3].u.ki.wVk = 0x11; a[3].u.ki.dwFlags = 2;
        SendInput(4, a, Marshal.SizeOf(typeof(INPUT)));
    }

    // hide every console window, return how many were hidden
    public static int HideConsoles()
    {
        int n = 0;
        EnumWindows(delegate(IntPtr w, IntPtr l) {
            if (!IsWindowVisible(w)) return true;
            StringBuilder sb = new StringBuilder(256);
            GetClassName(w, sb, 256);
            string cls = sb.ToString();
            if (cls == "ConsoleWindowClass" || cls == "CASCADIA_HOSTING_WINDOW_CLASS")
            {
                ShowWindow(w, 0);
                n++;
            }
            return true;
        }, IntPtr.Zero);
        return n;
    }

    public static IntPtr FindWindowByClass(string cls)
    {
        IntPtr found = IntPtr.Zero;
        EnumWindows(delegate(IntPtr w, IntPtr l) {
            StringBuilder sb = new StringBuilder(256);
            GetClassName(w, sb, 256);
            if (sb.ToString() == cls) { found = w; return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    // hide consoles, clear the foreground lock, bring the client forward, verify
    public static bool Activate(string cls)
    {
        HideConsoles();
        SystemParametersInfo(0x2003, 0, IntPtr.Zero, 2);
        IntPtr h = FindWindowByClass(cls);
        if (h == IntPtr.Zero) return false;
        if (IsIconic(h)) { ShowWindow(h, 9); System.Threading.Thread.Sleep(900); }
        for (int i = 0; i < 8; i++)
        {
            if (GetForegroundWindow() == h) return true;
            SwitchToThisWindow(h, true);
            System.Threading.Thread.Sleep(350);
        }
        return GetForegroundWindow() == h;
    }
}
