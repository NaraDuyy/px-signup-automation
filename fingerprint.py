"""Per-window fingerprint: UA, platform, viewport, timezone, locale, and
canvas/WebGL/hardware noise injected before the first script runs.

Each slot gets a deterministic-but-different profile derived from a seed, so
several windows on the same host look like several different machines.
"""
import json
import random

CHROMES = ["157.0.0.0", "156.0.0.0", "155.0.0.0", "154.0.0.0"]
PLATFORMS = ["Win32", "Win32", "Win32", "Win32"]
TIMEZONES = ["America/Sao_Paulo", "America/Fortaleza", "America/Manaus",
             "America/Belem", "America/Recife", "America/Cuiaba"]
LOCALES = ["en-US", "en-US", "en-US", "en-GB"]
SCREENS = [(1920, 1080), (1600, 900), (1536, 864), (1440, 900), (1366, 768),
           (2560, 1440), (1680, 1050)]
CORES = [4, 6, 8, 12, 16]
MEMORY = [4, 8, 8, 16]


def profile(seed):
    r = random.Random(seed)
    chrome = r.choice(CHROMES)
    w, h = r.choice(SCREENS)
    tz = r.choice(TIMEZONES)
    loc = r.choice(LOCALES)
    cores = r.choice(CORES)
    mem = r.choice(MEMORY)
    platform = r.choice(PLATFORMS)
    ua = (f"Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
          f"(KHTML, like Gecko) Chrome/{chrome} Safari/537.36")
    return {
        "seed": seed,
        "ua": ua,
        "platform": platform,
        "chrome": chrome,
        "width": w,
        "height": h,
        "scale": r.choice([1, 1, 1, 1.25]),
        "timezone": tz,
        "locale": loc,
        "cores": cores,
        "memory": mem,
        "webgl_vendor": r.choice(["Google Inc. (NVIDIA)",
                                  "Google Inc. (Intel)",
                                  "Google Inc. (AMD)"]),
        "webgl_renderer": r.choice([
            "ANGLE (NVIDIA, NVIDIA GeForce RTX 3060 Direct3D11 vs_5_0 ps_5_0, D3D11)",
            "ANGLE (Intel, Intel(R) UHD Graphics 630 Direct3D11 vs_5_0 ps_5_0, D3D11)",
            "ANGLE (AMD, AMD Radeon RX 6600 Direct3D11 vs_5_0 ps_5_0, D3D11)"]),
        "canvas_noise": r.uniform(0.0001, 0.002),
    }


NOISE_JS = r"""
(() => {
  const FP = __FP__;
  // automation markers
  try { Object.defineProperty(navigator, 'webdriver', {get: () => false}); } catch (e) {}
  try { if (!window.chrome) { window.chrome = {}; } if (!window.chrome.runtime) { window.chrome.runtime = {}; } } catch (e) {}
  try { Object.defineProperty(navigator, 'plugins', {get: () => [{name:'PDF Viewer'},{name:'Chrome PDF Viewer'},{name:'Chromium PDF Viewer'}]}); } catch (e) {}
  try { Object.defineProperty(navigator, 'mimeTypes', {get: () => [{type:'application/pdf'}]}); } catch (e) {}
  // navigator basics
  try {
    Object.defineProperty(navigator, 'hardwareConcurrency', {get: () => FP.cores});
    Object.defineProperty(navigator, 'deviceMemory', {get: () => FP.memory});
    Object.defineProperty(navigator, 'languages', {get: () => [FP.locale, 'en']});
    Object.defineProperty(navigator, 'platform', {get: () => FP.platform});
  } catch (e) {}
  // WebGL vendor/renderer
  try {
    const patch = (proto) => {
      const orig = proto.getParameter;
      proto.getParameter = function (p) {
        if (p === 37445) return FP.webgl_vendor;
        if (p === 37446) return FP.webgl_renderer;
        return orig.apply(this, arguments);
      };
    };
    patch(WebGLRenderingContext.prototype);
    if (window.WebGL2RenderingContext) patch(WebGL2RenderingContext.prototype);
  } catch (e) {}
  // canvas: tiny per-profile perturbation of a few pixels
  try {
    const toDataURL = HTMLCanvasElement.prototype.toDataURL;
    HTMLCanvasElement.prototype.toDataURL = function () {
      try {
        const ctx = this.getContext('2d');
        if (ctx && this.width > 8 && this.height > 8) {
          const d = ctx.getImageData(0, 0, 2, 2);
          for (let i = 0; i < d.data.length; i += 4) {
            d.data[i] = (d.data[i] + Math.round(FP.canvas_noise * 255)) % 255;
          }
          ctx.putImageData(d, 0, 0);
        }
      } catch (e) {}
      return toDataURL.apply(this, arguments);
    };
  } catch (e) {}
})();
"""


def apply(ws, rpc, fp):
    rpc(ws, "Network.setUserAgentOverride",
        {"userAgent": fp["ua"], "acceptLanguage": fp["locale"] + ",en;q=0.9",
         "platform": fp["platform"]})
    try:
        rpc(ws, "Emulation.setTimezoneOverride", {"timezoneId": fp["timezone"]})
    except Exception:
        pass
    try:
        rpc(ws, "Emulation.setLocaleOverride", {"locale": fp["locale"]})
    except Exception:
        pass
    # NOTE: no Emulation.setDeviceMetricsOverride -- forcing a large viewport on
    # a small WebView2 window changes Roblox's layout (the gender picker stops
    # being a button and the wizard stalls on Continue). The real window size is
    # itself a fine fingerprint component.
    try:
        rpc(ws, "Emulation.setAutomationOverride", {"enabled": False})
    except Exception:
        pass
    rpc(ws, "Page.addScriptToEvaluateOnNewDocument",
        {"source": NOISE_JS.replace("__FP__", json.dumps(fp))})
    # addScriptToEvaluateOnNewDocument only covers documents created after it is
    # registered, and on some targets it never fires at all -- apply the same
    # payload to the document that is already loaded so the profile is live now
    try:
        rpc(ws, "Runtime.evaluate",
            {"expression": NOISE_JS.replace("__FP__", json.dumps(fp))})
    except Exception:
        pass
