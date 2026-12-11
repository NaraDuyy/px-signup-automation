"""A real WebView2 host (the engine behind WinInetRobloxApp), driven in-process.

Uses the official WebView2 SDK assemblies (net462) + native WebView2Loader.dll to
host an Edge Chromium view like the Roblox app does. This gives:
  - CoreWebView2Settings.UserAgent  -> the full Roblox app identity
  - CookieManager.AddOrUpdateCookie -> plants Halva's _px3 set INCLUDING httpOnly
  - ExecuteScriptAsync              -> JS automation of the signup form
  - a CDP debug port for external inspection

The window stays open; automation runs on the UI thread via a timer.
"""

import os
import sys
import time

_HERE = os.path.dirname(os.path.abspath(__file__))
SDK = os.path.join(_HERE, "wv2sdk", "lib", "net462")
NATIVE = os.path.join(_HERE, "wv2sdk", "build", "native", "x64")
if not os.path.isdir(SDK):      # local dev copy keeps the SDK in the Hermes cache
    SDK = r"C:\Users\ADMIN\AppData\Local\hermes\cache\scratch\wv2sdk\lib\net462"
    NATIVE = r"C:\Users\ADMIN\AppData\Local\hermes\cache\scratch\wv2sdk\build\native\x64"
os.environ["PATH"] = NATIVE + ";" + os.environ.get("PATH", "")
sys.path.insert(0, SDK)

# pythonnet needs an explicit runtime in stripped environments (cron jobs):
# the default probe fails there. This host's WebView2 SDK assemblies are
# net462, and they need .NET Framework (netfx), not coreclr.
_FW = r"C:\Windows\Microsoft.NET\Framework64\v4.0.30319"
if os.path.isdir(_FW) and _FW.lower() not in os.environ.get("PATH", "").lower():
    os.environ["PATH"] = os.environ.get("PATH", "") + ";" + _FW
os.environ.setdefault("PYTHONNET_RUNTIME", "netfx")

import clr
clr.AddReference("System")
clr.AddReference("System.Windows.Forms")
clr.AddReference("System.Drawing")
clr.AddReference("Microsoft.Web.WebView2.Core")
clr.AddReference("Microsoft.Web.WebView2.WinForms")

import System
import System.Windows.Forms as WinForms
import System.Drawing as Drawing
from System import EventArgs
from Microsoft.Web.WebView2.WinForms import WebView2
from Microsoft.Web.WebView2.Core import (CoreWebView2Environment,
                                         CoreWebView2EnvironmentOptions,
                                         CoreWebView2Cookie)

PORT = int(os.environ.get("WV2_PORT", "9225"))
USER_DATA = os.environ.get("WV2_PROFILE",
                            os.path.join(os.environ.get("LOCALAPPDATA") or os.environ.get("TEMP") or _HERE, "wv2_profile"))
URL = os.environ.get("WV2_START_URL", "https://www.roblox.com/createaccount")
def _wv2_build():
    """WebView2 runtime version actually installed on this host.

    PX reads both navigator.userAgent and the client hints; asserting a Chrome/Edge
    version that differs from the runtime is a self-inflicted inconsistency, so the
    UA is built from the installed build instead of a hard-coded one.
    """
    base = os.path.join(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)"),
                        "Microsoft", "EdgeWebView", "Application")
    try:
        vs = [d for d in os.listdir(base) if d[:1].isdigit()]
        if vs:
            return max(vs, key=lambda s: [int(x) for x in s.split(".") if x.isdigit()][:3])
    except Exception:
        pass
    return "158.0.4370.61"

_WV2V = _wv2_build()
APP_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
          f"(KHTML, like Gecko) Chrome/{_WV2V} Safari/537.36 Edg/{_WV2V} "
          "RobloxNewBrowser Roblox/WinInetRobloxApp/0.747.0.7471481 "
          "(GlobalDist; RobloxDirectDownload) GAMEPADNAVIGATION")

INSTRUMENT = r"""
window.__net = [];
if (!window.__w) {
  window.__w = true;
  const of = fetch;
  window.fetch = async (...a) => {
    const r = await of.apply(this, a);
    try { r.clone().text().then(t => window.__net.push({u: String(a[0]&&a[0].url||a[0]), s: r.status, b: t.slice(0,300)})); } catch (e) {}
    return r;
  };
  const ox = XMLHttpRequest.prototype.open, os = XMLHttpRequest.prototype.send;
  XMLHttpRequest.prototype.open = function(m,u){ this.__u=u; return ox.apply(this,arguments); };
  XMLHttpRequest.prototype.send = function(){
    this.addEventListener('loadend', () => { try { window.__net.push({u:String(this.__u), s:this.status, b:String(this.responseText).slice(0,300)}); } catch(e){} });
    return os.apply(this, arguments);
  };
  try {
    if (window.PublicKeyCredential) {
      window.PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable = () => Promise.resolve(false);
    }
    if (navigator.credentials) {
      const deny = () => Promise.reject(new DOMException('not allowed','NotAllowedError'));
      navigator.credentials.create = deny;
      navigator.credentials.get = deny;
    }
  } catch (e) {}
}
'instrumented'
"""

CATCHUP = r"""
(() => {
  const p = document.getElementById('signup-v2-password');
  const pwVisible = !!(p && p.offsetParent !== null);
  const pwLen = (p && p.value ? p.value.length : 0) || 0;
  const lab = b => ((b.innerText||'') + ' ' + (b.getAttribute('aria-label')||''));
  const btns = Array.from(document.querySelectorAll('button,[role=button]'))
    .filter(b => b.offsetParent !== null);
  const en = text => btns.filter(b => lab(b).toLowerCase().includes(text)
    && !b.disabled && b.getAttribute('aria-disabled') !== 'true');
  const cont = en('continue')[0];
  const addpw = en('add password').filter(b => !/show\s*password/i.test(lab(b)))[0];
  if (!pwVisible && cont) { cont.click(); return 'clicked Continue (step 1)'; }
  if (pwVisible && !pwLen) {
    p.scrollIntoView({block:'center'});
    p.dispatchEvent(new PointerEvent('pointerdown', {bubbles:true}));
    p.dispatchEvent(new PointerEvent('pointerup', {bubbles:true}));
    p.dispatchEvent(new MouseEvent('mousedown', {bubbles:true}));
    p.dispatchEvent(new MouseEvent('mouseup', {bubbles:true}));
    p.focus();
    return 'password-visible';
  }
  if (pwLen && addpw) { addpw.click(); return 'clicked Add password'; }
  if (pwLen && cont) { cont.click(); return 'clicked Continue (submit)'; }
  return 'idle';
})()
"""


LOG_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                        "webview2_host.log")


def hlog(msg):
    with open(LOG_FILE, "a", encoding="utf-8") as f:
        f.write(msg + "\n")
    try:
        print(msg, flush=True)
    except Exception:
        pass


def _seed_from_template():
    """Copy a real app profile (device identity) into a fresh profile dir.

    The native client keeps one long-lived WebView2 profile per account, and its
    cookie jar carries RBXEventTrackerV2 (rbxid/rbxuid/browserid) — the device
    identity the site already knows. Our fleet otherwise starts every attempt
    with an empty jar. Account-bound cookies are dropped so the seeded identity
    is a device, not a login.
    """
    tpl = os.environ.get("WV2_TEMPLATE", "")
    if not tpl or not os.path.isdir(tpl):
        return
    try:
        if os.path.isdir(USER_DATA) and os.listdir(USER_DATA):
            return
        import shutil as _sht
        _sht.copytree(tpl, USER_DATA, dirs_exist_ok=True)
        ck = os.path.join(USER_DATA, "Default", "Network", "Cookies")
        dropped = 0
        if os.path.exists(ck):
            import sqlite3 as _sq
            for name in (".ROBLOSECURITY", "ARID", "RBXSessionTracker",
                         "RBXPaymentsFlowContext", "GuestData"):
                try:
                    con = _sq.connect(ck)
                    dropped += con.execute("delete from cookies where name=?", (name,)).rowcount
                    con.commit()
                    con.close()
                except Exception:
                    pass
        hlog(f"profile seeded from template (auth cookies dropped={dropped})")
    except Exception as e:
        hlog(f"template seed failed: {type(e).__name__}: {str(e)[:120]}")


def _dpi_aware():
    """Make WinForms units and UIA rects both physical pixels, so a 620x460
    window really is 620x460 and the challenge button stays on-screen."""
    try:
        import ctypes
        ctypes.windll.shcore.SetProcessDpiAwareness(2)
        return
    except Exception:
        pass
    try:
        ctypes.windll.user32.SetProcessDPIAware()
    except Exception:
        pass


_dpi_aware()


class Host:
    def __init__(self):
        self.form = WinForms.Form()
        self.form.Text = f"Roblox Signup (WebView2 host) :{PORT}"
        # Tile by port: parallel instances must not overlap, otherwise a click
        # aimed at one window lands on whichever window is on top.
        idx = max(0, PORT - 9225)
        self.form.StartPosition = WinForms.FormStartPosition.Manual
        wa = WinForms.Screen.PrimaryScreen.WorkingArea
        # DPI scaling is applied to this size, so keep it small enough that the
        # PHYSICAL window still fits the desktop (otherwise UIA rects fall
        # outside the screen and clicks cannot land).
        w = min(620, max(360, wa.Width - 200))
        h = min(460, max(280, wa.Height - 200))
        self.form.Size = Drawing.Size(w, h)
        # Keep every instance on the primary monitor: a large port offset used to
        # push the window to x=3840, off-screen, where no click could land.
        # Every instance sits inside the smallest screen the profiles claim, so
        # screenX/screenY never contradict screen.width/height. Clicks are CDP
        # events addressed to one target, so overlapping windows are harmless.
        self.form.Location = Drawing.Point(24 + (idx % 7) * 6, 24 + (idx % 5) * 6)
        self.wv = WebView2()
        self.wv.Dock = WinForms.DockStyle.Fill
        self.form.Controls.Add(self.wv)
        self.form.Show()
        if os.environ.get("WV2_TOPMOST") == "1":
            try:
                self.form.TopMost = True
                self.form.Activate()
                self.form.BringToFront()
            except Exception:
                pass
        self.env = None
        self.step = 0
        self.cookies_planted = False
        self.solve = {}

    def boot(self):
        opts = CoreWebView2EnvironmentOptions()
        proxy_config = None
        pcfg = None
        try:
            import proxy_config as _pc
            proxy_config = _pc
            pcfg = _pc.load()
        except Exception as e:
            hlog(f"proxy_config error: {type(e).__name__}: {str(e)[:120]}")
        extra = os.environ.get("WV2_EXTRA_ARGS", "").strip()
        if pcfg:
            opts.AdditionalBrowserArguments = (
                f"--remote-debugging-port={PORT} "
                f"--proxy-server={pcfg['host']}:{pcfg['port']}")
            if extra:
                opts.AdditionalBrowserArguments += " " + extra
                hlog(f"extra args: {extra}")
            hlog(f"proxy set: {pcfg['host']} (proxy.txt)")
        else:
            opts.AdditionalBrowserArguments = f"--remote-debugging-port={PORT}"
            if extra:
                opts.AdditionalBrowserArguments += " " + extra
                hlog(f"extra args: {extra}")
            hlog("DIRECT connection (no proxy)")
        _seed_from_template()
        self.env = CoreWebView2Environment.CreateAsync(
            None, USER_DATA, opts).GetAwaiter().GetResult()
        hlog("environment created")

        from System import Action
        from System.Threading.Tasks import Task as NetTask

        def do_ready():
            try:
                wv = self.wv.CoreWebView2
                wv.Settings.UserAgent = APP_UA
                wv.Settings.Language = "en-US"

                def on_auth(sender, e):
                    try:
                        import proxy_config
                        user, password = proxy_config.credentials()
                        if user is not None and password is not None:
                            e.Response.UserName = user
                            e.Response.Password = password
                            hlog("proxy auth answered (proxy.txt)")
                        else:
                            hlog("proxy auth requested but no credentials configured")
                    except Exception as ex:
                        hlog(f"auth handler error: {type(ex).__name__}")
                wv.BasicAuthenticationRequested += on_auth

                def on_nav(sender, e):
                    extra = ""
                    if getattr(e, "WebErrorStatus", None) is not None:
                        extra = f" ok={getattr(e, 'IsSuccess', '?')} err={e.WebErrorStatus}"
                    hlog(f"nav event -> {e.Uri[:110]}{extra}")
                wv.NavigationStarting += on_nav
                wv.NavigationCompleted += on_nav
                # Apply the window fingerprint BEFORE the first navigation. The
                # driver used to set it after the form rendered, so the PX sensor
                # initialised on a raw Edge WebView2 document and then saw the UA
                # change to Chrome mid-session. Same seed as the driver, so its
                # later apply() is a no-op that agrees.
                try:
                    import json as _json

                    import fingerprint as _fp
                    _p = _fp.profile(int(os.environ.get("WV2_SEED", "1")))
                    _cdp = wv
                    _t = _cdp.CallDevToolsProtocolMethodAsync(
                        "Network.setUserAgentOverride",
                        _json.dumps({"userAgent": _p["ua"],
                                     "acceptLanguage": _p["locale"] + ",en;q=0.9",
                                     "platform": _p["platform"],
                                     "userAgentMetadata": _fp._ua_metadata(_p["ua"])}))
                    _t.Wait(3000)
                    _t = _cdp.CallDevToolsProtocolMethodAsync(
                        "Emulation.setTimezoneOverride",
                        _json.dumps({"timezoneId": _p["timezone"]}))
                    _t.Wait(3000)
                    hlog(f"pre-nav fingerprint set: tz={_p['timezone']}")
                except Exception as ex:
                    hlog(f"pre-nav fingerprint failed: {type(ex).__name__}: {str(ex)[:120]}")
                if URL and URL != "about:blank":
                    wv.Navigate(URL)
                    hlog(f"boot done; Navigate({URL[:60]}) called")
                else:
                    # no start URL: WebView2 already sits on about:blank, and a
                    # queued Navigate() here lands AFTER the driver's navigation
                    # and silently cancels it (the page snaps back to about:blank)
                    hlog("boot done; no start navigation (driver navigates)")
            except Exception as e:
                hlog(f"on_ready failed: {type(e).__name__}: {str(e)[:200]}")

        def on_ready(t):
            # CoreWebView2 is UI-thread bound: marshal back via BeginInvoke.
            if t.IsFaulted:
                hlog(f"webview task FAULTED: {t.Exception}")
                return
            self.form.BeginInvoke(Action(do_ready))

        task = self.wv.EnsureCoreWebView2Async(self.env)
        task.ContinueWith(Action[NetTask](on_ready))
        hlog("EnsureCoreWebView2Async started (non-blocking)")

    def plant_cookies(self):
        wv = self.wv.CoreWebView2
        cm = wv.CookieManager
        for name, value in self.solve.get("cookies", {}).items():
            c = cm.CreateCookie(name, value, ".roblox.com", "/")
            cm.AddOrUpdateCookie(c)
            print(f"  cookie {name} planted (httpOnly allowed)", flush=True)

    def tick(self):
        here = os.path.dirname(os.path.abspath(__file__))
        cmd_path = os.path.join(here, "host_cmd.txt")
        if os.path.exists(cmd_path):
            try:
                cmd = open(cmd_path, encoding="utf-8").read().strip()
                os.remove(cmd_path)
                wv = self.wv.CoreWebView2
                if cmd.startswith("nav "):
                    wv.Navigate(cmd[4:])
                    hlog(f"host nav: {cmd[4:90]}")
            except Exception as e:
                hlog(f"host cmd failed: {type(e).__name__}: {str(e)[:120]}")

        # Fire-and-forget page state probe (blocking here would deadlock the UI thread).
        from System import Action
        from System.Threading.Tasks import Task as NetTask
        try:
            wv = self.wv.CoreWebView2
            if wv is not None:
                def on_state(t):
                    try:
                        with open(os.path.join(here, "host_state.txt"), "w",
                                  encoding="utf-8") as f:
                            f.write(str(t.Result))
                    except Exception:
                        pass
                wv.ExecuteScriptAsync(
                    "JSON.stringify({u: location.href, "
                    "b: (document.body ? document.body.innerText.slice(0,200) : '')})"
                ).ContinueWith(Action[NetTask](on_state))
        except Exception:
            pass


def main():
    # pythonnet threads start MTA; WinForms/WebView2 need STA.
    import System.Threading as _st
    _st.Thread.CurrentThread.SetApartmentState(_st.ApartmentState.STA)

    host = Host()

    def on_tick(sender, args):
        try:
            host.tick()
        except Exception as e:
            print(f"  tick error: {type(e).__name__}: {str(e)[:120]}", flush=True)

    timer = WinForms.Timer()
    timer.Interval = 4000
    timer.Tick += on_tick
    timer.Start()

    # boot after the form loop starts
    boot_timer = WinForms.Timer()
    boot_timer.Interval = 800
    def on_boot(sender, args):
        boot_timer.Stop()
        try:
            host.boot()
        except Exception as e:
            print(f"boot failed: {type(e).__name__}: {str(e)[:200]}", flush=True)
    boot_timer.Tick += on_boot
    boot_timer.Start()

    WinForms.Application.Run(host.form)
    return 0


if __name__ == "__main__":
    sys.exit(main())
