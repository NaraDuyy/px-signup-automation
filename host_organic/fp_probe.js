(()=>{
  const out = {};
  out.ua = navigator.userAgent;
  try{ out.uad = navigator.userAgentData ? JSON.stringify({brands: navigator.userAgentData.brands, mobile: navigator.userAgentData.mobile, platform: navigator.userAgentData.platform}) : null; }catch(e){ out.uad = "ERR "+e; }
  out.platform = navigator.platform;
  out.langs = (navigator.languages||[]).join(",");
  out.hc = navigator.hardwareConcurrency;
  out.dm = navigator.deviceMemory;
  out.mtp = navigator.maxTouchPoints;
  out.tz = Intl.DateTimeFormat().resolvedOptions().timeZone;
  out.tzoff = new Date().getTimezoneOffset();
  out.scr = [screen.width, screen.height, screen.availWidth, screen.availHeight, screen.colorDepth].join("x");
  out.dpr = devicePixelRatio;
  out.vp = innerWidth + "x" + innerHeight;
  out.plugins = navigator.plugins ? navigator.plugins.length : -1;
  out.mem = (performance.memory ? Math.round(performance.memory.jsHeapSizeLimit/1048576) : null);
  out.conn = navigator.connection ? (navigator.connection.effectiveType||"") + "/" + (navigator.connection.downlink||"") : null;
  try {
    const c = document.createElement("canvas");
    const gl = c.getContext("webgl") || c.getContext("experimental-webgl");
    const dbg = gl && gl.getExtension("WEBGL_debug_renderer_info");
    out.gl = gl ? JSON.stringify({v: gl.getParameter(gl.VENDOR), r: gl.getParameter(gl.RENDERER),
      uv: dbg ? gl.getParameter(dbg.UNMASKED_VENDOR_WEBGL) : null,
      ur: dbg ? gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL) : null,
      ver: gl.getParameter(gl.VERSION), sl: gl.getParameter(gl.SHADING_LANGUAGE_VERSION),
      tex: gl.getParameter(gl.MAX_TEXTURE_SIZE), exts: gl.getSupportedExtensions().length}) : null;
  } catch(e) { out.gl = "ERR " + e; }
  try {
    const c2 = document.createElement("canvas");
    const gl2 = c2.getContext("webgl2");
    out.gl2 = gl2 ? gl2.getParameter(gl2.VERSION) : null;
  } catch(e) { out.gl2 = "ERR"; }
  try { out.audio = (new (window.AudioContext||window.webkitAudioContext)()).sampleRate; } catch(e) { out.audio = -1; }
  try { out.fonts = document.fonts ? document.fonts.size : -1; } catch(e) { out.fonts = -1; }
  return JSON.stringify(out);
})()
