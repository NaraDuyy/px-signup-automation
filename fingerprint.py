"""Per-window fingerprint: UA, platform, viewport, timezone, locale, and
canvas/WebGL/hardware noise injected before the first script runs.

Each slot gets a deterministic-but-different profile derived from a seed, so
several windows on the same host look like several different machines.
"""
import json
import os
import random

# the engine on the hosts is WebView2 158.0.4370.61; a UA that says 154-157
# contradicts the browser reporting it, so keep the reduced form of the
# real runtime version and nothing else
CHROMES = ["158.0.0.0"]
PLATFORMS = ["Win32", "Win32", "Win32", "Win32"]
# Must match the exit country. These were Brazilian (America/Sao_Paulo etc.) from
# the Brazil-region build; the pool now exits in the US, and a US residential IP
# reporting a Brazilian timezone is exactly the inconsistency PX scores on.
# PROFILE_TZ / PROFILE_LOCALE pin them when the pool exits somewhere else
# (e.g. PROFILE_TZ=Asia/Dhaka for a BD residential batch).
TIMEZONES = ["America/New_York", "America/Chicago", "America/Denver",
             "America/Los_Angeles", "America/Phoenix", "America/Detroit",
             "America/Indianapolis"]
LOCALES = ["en-US", "en-US", "en-US", "en-US"]
_TZ_PIN = [t.strip() for t in (os.environ.get("PROFILE_TZ") or "").split(",") if t.strip()]
_LOC_PIN = [t.strip() for t in (os.environ.get("PROFILE_LOCALE") or "").split(",") if t.strip()]
SCREENS = [(1920, 1080), (1600, 900), (1536, 864), (1440, 900), (1366, 768),
           (2560, 1440), (1680, 1050)]
CORES = [4, 6, 8, 12, 16]
MEMORY = [4, 8, 8, 16]


def profile(seed):
    r = random.Random(seed)
    chrome = r.choice(CHROMES)
    w, h = r.choice(SCREENS)
    tz = r.choice(_TZ_PIN or TIMEZONES)
    loc = r.choice(_LOC_PIN or LOCALES)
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
  // WebGL: vendor/renderer strings are the least of it. A software rasterizer
  // (SwiftShader) exposes different MAX_* limits, precision formats and an
  // extension set containing mobile texture formats -- a logical contradiction
  // next to a claimed Windows D3D11 device. Match a real Windows ANGLE profile.
  try {
    const P = {MAX_TEXTURE_SIZE: 16384, MAX_RENDERBUFFER_SIZE: 16384,
      MAX_VERTEX_UNIFORM_VECTORS: 4096, MAX_FRAGMENT_UNIFORM_VECTORS: 1024,
      MAX_VARYING_VECTORS: 30, MAX_COMBINED_TEXTURE_IMAGE_UNITS: 32,
      MAX_VERTEX_TEXTURE_IMAGE_UNITS: 16, MAX_TEXTURE_IMAGE_UNITS: 16,
      MAX_CUBE_MAP_TEXTURE_SIZE: 16384, MAX_3D_TEXTURE_SIZE: 2048,
      MAX_ARRAY_TEXTURE_LAYERS: 2048, MAX_DRAW_BUFFERS: 8,
      MAX_COLOR_ATTACHMENTS: 8, MAX_SAMPLES: 16,
      MAX_UNIFORM_BUFFER_BINDINGS: 24,
      MAX_TRANSFORM_FEEDBACK_SEPARATE_ATTRIBS: 4};
    const A = {MAX_VIEWPORT_DIMS: [32767, 32767],
      ALIASED_POINT_SIZE_RANGE: [1, 1024], ALIASED_LINE_WIDTH_RANGE: [1, 1]};
    const EXT = ["EXT_clip_control", "EXT_color_buffer_float",
      "EXT_color_buffer_half_float", "EXT_conservative_depth", "EXT_depth_clamp",
      "EXT_float_blend", "EXT_polygon_offset_clamp", "EXT_render_snorm",
      "EXT_texture_compression_bptc", "EXT_texture_compression_rgtc",
      "EXT_texture_filter_anisotropic", "EXT_texture_mirror_clamp_to_edge",
      "EXT_texture_norm16", "KHR_parallel_shader_compile",
      "NV_shader_noperspective_interpolation", "OES_draw_buffers_indexed",
      "OES_sample_variables", "OES_shader_multisample_interpolation",
      "OES_texture_float_linear", "OVR_multiview2", "WEBGL_blend_func_extended",
      "WEBGL_clip_cull_distance", "WEBGL_compressed_texture_s3tc",
      "WEBGL_compressed_texture_s3tc_srgb", "WEBGL_debug_renderer_info",
      "WEBGL_debug_shaders", "WEBGL_lose_context", "WEBGL_multi_draw",
      "WEBGL_polygon_mode", "WEBGL_provoking_vertex",
      "WEBGL_shader_pixel_local_storage", "WEBGL_stencil_texturing"];
    const patchGl = (proto) => {
      if (!proto) return;
      const rev = {}, revArr = {};
      Object.keys(P).forEach(k => { if (proto[k] !== undefined) rev[String(proto[k])] = P[k]; });
      Object.keys(A).forEach(k => { if (proto[k] !== undefined) revArr[String(proto[k])] = k; });
      const og = proto.getParameter;
      proto.getParameter = function (p) {
        const s = String(p);
        if (s in rev) return rev[s];
        if (s in revArr) return new Int32Array(A[revArr[s]]);
        if (p === 37445) return FP.webgl_vendor;
        if (p === 37446) return FP.webgl_renderer;
        return og.apply(this, arguments);
      };
      const ogp = proto.getShaderPrecisionFormat;
      if (ogp) proto.getShaderPrecisionFormat = function () {
        const r = ogp.apply(this, arguments);
        return r ? {rangeMin: 127, rangeMax: 127, precision: 23} : r;
      };
      proto.getSupportedExtensions = function () { return EXT.slice(); };
      const ge = proto.getExtension;
      proto.getExtension = function (n) {
        if (EXT.indexOf(n) === -1) return null;
        return ge.apply(this, arguments);
      };
    };
    patchGl(window.WebGLRenderingContext && WebGLRenderingContext.prototype);
    patchGl(window.WebGL2RenderingContext && WebGL2RenderingContext.prototype);
  } catch (e) {}
  // A Windows desktop always has a taskbar, so availHeight < height. The values
  // come from the profile: a fixed 1920x1080 for every session was entropy we
  // were throwing away (the real window is only ~620x460, so any screen at or
  // above that is consistent with window.outerWidth).
  try {
    const S = {width: FP.width, height: FP.height,
               availWidth: FP.width, availHeight: FP.height - 40,
               colorDepth: 24, pixelDepth: 24};
    Object.keys(S).forEach(k => Object.defineProperty(screen, k, {get: () => S[k]}));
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


def _ua_metadata(ua):
    """Client hints that match the UA.

    Network.setUserAgentOverride with only a userAgent string nukes
    navigator.userAgentData: brands comes back as [] and platform as "", which no
    real Chrome ever reports. Pass the metadata explicitly.
    """
    import re as _re
    m = _re.search(r"Chrome/(\d+)\.([\d.]+)", ua)
    major = m.group(1) if m else "157"
    full = f"{m.group(1)}.{m.group(2)}" if m else "157.0.0.0"
    return {
        "brands": [
            {"brand": "Not?A_Brand", "version": "24"},
            {"brand": "Chromium", "version": major},
            {"brand": "Google Chrome", "version": major},
        ],
        "fullVersionList": [
            {"brand": "Not?A_Brand", "version": "24.0.0.0"},
            {"brand": "Chromium", "version": full},
            {"brand": "Google Chrome", "version": full},
        ],
        "fullVersion": full,
        "platform": "Windows",
        "platformVersion": "10.0.0",
        "architecture": "x86",
        "model": "",
        "mobile": False,
        "bitness": "64",
        "wow64": False,
    }


def apply(ws, rpc, fp):
    """Install the identity and return the steps that failed (empty == complete).

    A silently skipped override leaves the session contradicting itself -- UA
    swapped but timezone real, or the new-document script missing -- which is
    exactly the internal mismatch a fingerprinter looks for. Every step records
    its failure instead of swallowing it.
    """
    fails = []

    def step(name, method, params):
        try:
            rpc(ws, method, params)
        except Exception as exc:
            fails.append(f"{name}:{type(exc).__name__}")

    step("ua", "Network.setUserAgentOverride",
         {"userAgent": fp["ua"], "acceptLanguage": fp["locale"] + ",en;q=0.9",
          "platform": fp["platform"], "userAgentMetadata": _ua_metadata(fp["ua"])})
    step("tz", "Emulation.setTimezoneOverride", {"timezoneId": fp["timezone"]})
    step("locale", "Emulation.setLocaleOverride", {"locale": fp["locale"]})
    # NOTE: no Emulation.setDeviceMetricsOverride -- forcing a large viewport on
    # a small WebView2 window changes the site's layout (the gender picker stops
    # being a button and the wizard stalls on Continue). The real window size is
    # itself a fine fingerprint component.
    step("automation", "Emulation.setAutomationOverride", {"enabled": False})
    src = NOISE_JS.replace("__FP__", json.dumps(fp))
    # addScriptToEvaluateOnNewDocument only covers documents created after it is
    # registered; the live evaluate patches the document that is already loaded.
    # Both are needed: the first is what an anti-bot script sees at document
    # start, the second covers a page that was opened before we attached.
    step("script", "Page.addScriptToEvaluateOnNewDocument", {"source": src})
    step("live", "Runtime.evaluate", {"expression": src})
    return fails
