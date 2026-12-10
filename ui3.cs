using System;
using System.Text;
using System.Runtime.InteropServices;

public class UI3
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
    [DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint tid, ref GUITHREADINFO gti);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint attach, uint to, bool on);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
    [DllImport("user32.dll")] public static extern short VkKeyScan(char ch);
    [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint code, uint mapType);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int v);
    [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr v);

    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int x; public int y; }
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int l; public int t; public int r; public int b; }
    [StructLayout(LayoutKind.Sequential)] public struct GUITHREADINFO {
        public int cbSize; public int flags; public IntPtr hwndActive; public IntPtr hwndFocus;
        public IntPtr hwndCapture; public IntPtr hwndMenuOwner; public IntPtr hwndMoveSize; public IntPtr hwndCaret; public RECT rcCaret;
    }

    [StructLayout(LayoutKind.Sequential)] public struct KEYBDINPUT { public ushort wVk; public ushort wScan; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
    [StructLayout(LayoutKind.Sequential)] public struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
    [StructLayout(LayoutKind.Sequential)] public struct HARDWAREINPUT { public uint uMsg; public ushort wParamL; public ushort wParamH; }
    [StructLayout(LayoutKind.Explicit)] public struct INPUTUNION { [FieldOffset(0)] public KEYBDINPUT ki; [FieldOffset(0)] public MOUSEINPUT mi; [FieldOffset(0)] public HARDWAREINPUT hi; }
    [StructLayout(LayoutKind.Sequential)] public struct INPUT { public uint type; public INPUTUNION u; }
    [DllImport("user32.dll")] public static extern uint SendInput(uint n, INPUT[] arr, int size);

    const uint KUP = 0x0002;
    const uint SCAN = 0x0008;

    public static string DpiAware()
    {
        try { if (SetProcessDpiAwarenessContext(new IntPtr(-4))) return "pmv2"; } catch { }
        try { if (SetProcessDpiAwarenessContext(new IntPtr(-3))) return "pmv1"; } catch { }
        try { if (SetProcessDpiAwarenessContext(new IntPtr(-2))) return "sys"; } catch { }
        try { SetProcessDpiAwareness(1); return "shcore"; } catch { }
        try { if (SetProcessDPIAware()) return "legacy"; } catch { }
        return "none";
    }

    // absolute move across the whole virtual desktop (not just the primary monitor)
    public static void AbsMoveVD(int x, int y)
    {
        int vx = GetSystemMetrics(76), vy = GetSystemMetrics(77);
        int vw = GetSystemMetrics(78), vh = GetSystemMetrics(79);
        if (vw <= 0) vw = GetSystemMetrics(0);
        if (vh <= 0) vh = GetSystemMetrics(1);
        INPUT[] a = new INPUT[1];
        a[0].type = 0;
        a[0].u.mi.dx = (int)((long)(x - vx) * 65535 / (vw - 1));
        a[0].u.mi.dy = (int)((long)(y - vy) * 65535 / (vh - 1));
        a[0].u.mi.dwFlags = 0x8001 | 0x4000;
        SendInput(1, a, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void Btn(uint flags)
    {
        INPUT[] a = new INPUT[1];
        a[0].type = 0;
        a[0].u.mi.dwFlags = flags;
        SendInput(1, a, Marshal.SizeOf(typeof(INPUT)));
    }

    // hover first, then click, with frame gaps an engine can sample
    public static void ClickVD(int x, int y, int holdMs)
    {
        AbsMoveVD(x, y);
        System.Threading.Thread.Sleep(120);
        AbsMoveVD(x, y);
        System.Threading.Thread.Sleep(180);
        Btn(0x0002);
        System.Threading.Thread.Sleep(holdMs);
        Btn(0x0004);
        System.Threading.Thread.Sleep(120);
    }

    // Scan-only events (wVk = 0 + SCAN) are ignored by engines that read virtual-key
    // codes; this sends a genuine VK key event instead.
    public static void VkKey(ushort vk, bool down)
    {
        INPUT[] a = new INPUT[1];
        a[0].type = 1;
        a[0].u.ki.wVk = vk;
        a[0].u.ki.wScan = (ushort)MapVirtualKey(vk, 0);
        a[0].u.ki.dwFlags = down ? 0u : 0x0002u;
        SendInput(1, a, Marshal.SizeOf(typeof(INPUT)));
    }

    public static int VkType(string s)
    {
        int n = 0;
        foreach (char ch in s)
        {
            short vk = VkKeyScan(ch);
            if (vk == -1) continue;
            ushort key = (ushort)(vk & 0xFF);
            bool shift = (((vk >> 8) & 1) != 0);
            if (shift) VkKey(0x10, true);
            VkKey(key, true);
            System.Threading.Thread.Sleep(28);
            VkKey(key, false);
            if (shift) VkKey(0x10, false);
            System.Threading.Thread.Sleep(42);
            n++;
        }
        return n;
    }

    public static void ScanKey(ushort vk, bool down, bool shift)
    {
        uint sc = MapVirtualKey(vk, 0);
        INPUT[] a = new INPUT[shift ? 2 : 1];
        int i = 0;
        if (shift) { a[i].type = 1; a[i].u.ki.wVk = 0; a[i].u.ki.wScan = (ushort)MapVirtualKey(0x10, 0); a[i].u.ki.dwFlags = SCAN | (down ? 0u : KUP); i++; }
        a[i].type = 1; a[i].u.ki.wVk = 0; a[i].u.ki.wScan = (ushort)sc; a[i].u.ki.dwFlags = SCAN | (down ? 0u : KUP);
        SendInput((uint)a.Length, a, Marshal.SizeOf(typeof(INPUT)));
    }

    // scan-code text: the channel engines that read key state / Raw Input actually see
    public static int TypeScan(string s)
    {
        int n = 0;
        foreach (char ch in s)
        {
            short vk = VkKeyScan(ch);
            if (vk == -1) continue;
            ushort key = (ushort)(vk & 0xFF);
            bool shift = (((vk >> 8) & 1) != 0);
            ScanKey(key, true, shift);
            System.Threading.Thread.Sleep(18);
            ScanKey(key, false, shift);
            System.Threading.Thread.Sleep(45);
            n++;
        }
        return n;
    }

    // both channels for one string: scan code then unicode fallback
    public static int TypeScanUni(string s)
    {
        int n = TypeScan(s);
        System.Threading.Thread.Sleep(120);
        // One SendInput per character. Batching them (the old behaviour) is why a
        // field took exactly one character: the engine consumes one key per frame
        // and drops the rest of the burst.
        foreach (char ch in s)
        {
            INPUT[] buf = new INPUT[2];
            buf[0].type = 1; buf[0].u.ki.wVk = 0; buf[0].u.ki.wScan = (ushort)ch; buf[0].u.ki.dwFlags = 0x0004;
            buf[1].type = 1; buf[1].u.ki.wVk = 0; buf[1].u.ki.wScan = (ushort)ch; buf[1].u.ki.dwFlags = 0x0006;
            SendInput(2, buf, Marshal.SizeOf(typeof(INPUT)));
            System.Threading.Thread.Sleep(40);
        }
        return n;
    }

    public static void Key(byte vk)
    {
        INPUT[] a = new INPUT[2];
        a[0].type = 1; a[0].u.ki.wVk = vk; a[0].u.ki.dwFlags = 0;
        a[1].type = 1; a[1].u.ki.wVk = vk; a[1].u.ki.dwFlags = 2;
        SendInput(2, a, Marshal.SizeOf(typeof(INPUT)));
    }

    public static void KeyCtrl(byte vk)
    {
        INPUT[] a = new INPUT[4];
        a[0].type = 1; a[0].u.ki.wVk = 0x11; a[0].u.ki.dwFlags = 0;
        a[1].type = 1; a[1].u.ki.wVk = vk; a[1].u.ki.dwFlags = 0;
        a[2].type = 1; a[2].u.ki.wVk = vk; a[2].u.ki.dwFlags = 2;
        a[3].type = 1; a[3].u.ki.wVk = 0x11; a[3].u.ki.dwFlags = 2;
        SendInput(4, a, Marshal.SizeOf(typeof(INPUT)));
    }

    public static string Focus(IntPtr hwnd)
    {
        uint pid;
        uint tid = GetWindowThreadProcessId(hwnd, out pid);
        GUITHREADINFO g = new GUITHREADINFO();
        g.cbSize = Marshal.SizeOf(typeof(GUITHREADINFO));
        bool ok = GetGUIThreadInfo(tid, ref g);
        POINT p; GetCursorPos(out p);
        return "fg=" + (GetForegroundWindow() == hwnd) + " ok=" + ok + " focusHwnd=" + g.hwndFocus + " activeHwnd=" + g.hwndActive + " cursor=" + p.x + "," + p.y;
    }

    public static bool HasCaret(string cls)
    {
        IntPtr h = FindWindowByClass(cls);
        if (h == IntPtr.Zero) return false;
        uint pid;
        uint tid = GetWindowThreadProcessId(h, out pid);
        GUITHREADINFO g = new GUITHREADINFO();
        g.cbSize = Marshal.SizeOf(typeof(GUITHREADINFO));
        if (!GetGUIThreadInfo(tid, ref g)) return false;
        return (g.hwndCaret != IntPtr.Zero) || ((g.flags & 1) != 0);
    }

    public static string CaretInfo(string cls)
    {
        IntPtr h = FindWindowByClass(cls);
        if (h == IntPtr.Zero) return "nocaret";
        uint pid;
        uint tid = GetWindowThreadProcessId(h, out pid);
        GUITHREADINFO g = new GUITHREADINFO();
        g.cbSize = Marshal.SizeOf(typeof(GUITHREADINFO));
        if (!GetGUIThreadInfo(tid, ref g)) return "nogti";
        return "caret=" + g.hwndCaret + " flags=" + g.flags + " rc=" + g.rcCaret.l + "," + g.rcCaret.t + "," + g.rcCaret.r + "," + g.rcCaret.b;
    }

    public static int HideConsoles()
    {
        int n = 0;
        EnumWindows(delegate(IntPtr w, IntPtr l) {
            if (!IsWindowVisible(w)) return true;
            StringBuilder sb = new StringBuilder(256);
            GetClassName(w, sb, 256);
            string cls = sb.ToString();
            if (cls == "ConsoleWindowClass" || cls == "CASCADIA_HOSTING_WINDOW_CLASS") { ShowWindow(w, 0); n++; }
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

    // The signup client stopped exposing a findable 'WINDOWSCLIENT' top-level class on
    // new builds, so FindWindowByClass returns 0 and every Activate/click silently
    // no-ops. Resolve by owning process and take the largest visible window.
    public static IntPtr FindWindowByProcess(string proc)
    {
        IntPtr found = IntPtr.Zero;
        var pids = new System.Collections.Generic.HashSet<uint>();
        foreach (var p in System.Diagnostics.Process.GetProcessesByName(proc)) pids.Add((uint)p.Id);
        if (pids.Count == 0) return IntPtr.Zero;
        long best = 0;
        EnumWindows(delegate(IntPtr w, IntPtr l) {
            if (!IsWindowVisible(w)) return true;
            uint pid;
            GetWindowThreadProcessId(w, out pid);
            if (!pids.Contains(pid)) return true;
            RECT r;
            if (!GetWindowRect(w, out r)) return true;
            long area = (long)(r.r - r.l) * (r.b - r.t);
            if (area > best) { best = area; found = w; }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static bool ActivateHandle(IntPtr h)
    {
        HideConsoles();
        SystemParametersInfo(0x2003, 0, IntPtr.Zero, 2);
        if (h == IntPtr.Zero) return false;
        if (IsIconic(h)) { ShowWindow(h, 9); System.Threading.Thread.Sleep(900); }
        uint pid;
        uint tid = GetWindowThreadProcessId(h, out pid);
        uint cur = GetCurrentThreadId();
        for (int i = 0; i < 12; i++)
        {
            SetWindowPos(h, (IntPtr)(-1), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0040);
            AttachThreadInput(cur, tid, true);
            BringWindowToTop(h);
            SetForegroundWindow(h);
            AttachThreadInput(cur, tid, false);
            System.Threading.Thread.Sleep(250);
            if (GetForegroundWindow() == h) return true;
        }
        return GetForegroundWindow() == h;
    }

    public static bool Activate(string cls)
    {
        HideConsoles();
        SystemParametersInfo(0x2003, 0, IntPtr.Zero, 2);
        IntPtr h = FindWindowByClass(cls);
        if (h == IntPtr.Zero) return false;
        if (IsIconic(h)) { ShowWindow(h, 9); System.Threading.Thread.Sleep(900); }
        uint pid;
        uint tid = GetWindowThreadProcessId(h, out pid);
        uint cur = GetCurrentThreadId();
        for (int i = 0; i < 12; i++)
        {
            SetWindowPos(h, (IntPtr)(-1), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0040);
            AttachThreadInput(cur, tid, true);
            BringWindowToTop(h);
            SetForegroundWindow(h);
            AttachThreadInput(cur, tid, false);
            System.Threading.Thread.Sleep(250);
            if (GetForegroundWindow() == h) return true;
        }
        return GetForegroundWindow() == h;
    }

    public static void Topmost(string cls, bool on)
    {
        IntPtr h = FindWindowByClass(cls);
        if (h != IntPtr.Zero) SetWindowPos(h, (IntPtr)(on ? -1 : -2), 0, 0, 0, 0, 0x0001 | 0x0002);
    }

    public static void Maximize(string cls)
    {
        IntPtr h = FindWindowByClass(cls);
        if (h != IntPtr.Zero) ShowWindow(h, 3);
    }

    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);

    public static RECT RectOf(string cls)
    {
        RECT r = new RECT();
        IntPtr h = FindWindowByClass(cls);
        if (h != IntPtr.Zero) GetWindowRect(h, out r);
        return r;
    }
}
