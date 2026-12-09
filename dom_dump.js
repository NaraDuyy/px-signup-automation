(function () {
  function xp(e) {
    if (!e || e.nodeType !== 1) return '';
    if (e.id) return '//*[@id="' + e.id + '"]';
    var parts = [];
    while (e && e.nodeType === 1 && parts.length < 6) {
      var i = 1, sib = e;
      while ((sib = sib.previousElementSibling)) if (sib.tagName === e.tagName) i++;
      var cls = '';
      if (e.className && typeof e.className === 'string' && e.className.trim()) {
        cls = '.' + e.className.trim().split(/\s+/).slice(0, 2).join('.');
      }
      parts.unshift(e.tagName.toLowerCase() + cls + '[' + i + ']');
      e = e.parentElement;
    }
    return '/' + parts.join('/');
  }
  function vis(e) {
    var r = e.getBoundingClientRect();
    if (r.width <= 1 || r.height <= 1) return false;
    var st = getComputedStyle(e);
    return !(st.display === 'none' || st.visibility === 'hidden' || st.opacity === '0');
  }
  var re = /unknown error|something went wrong|try again|challenge|error occurred|captcha/i;
  var hits = [];
  Array.from(document.querySelectorAll('body *')).slice(0, 4000).forEach(function (e) {
    if (e.children.length) return;
    var t = (e.innerText || e.textContent || '').trim();
    if (!t || t.length > 160 || !re.test(t)) return;
    hits.push({
      tag: e.tagName.toLowerCase(),
      id: e.id || '',
      cls: (typeof e.className === 'string' ? e.className.slice(0, 60) : ''),
      xp: xp(e),
      vis: vis(e),
      txt: t.slice(0, 120)
    });
  });
  var ifr = Array.from(document.querySelectorAll('iframe')).map(function (f) {
    return {
      src: (f.src || '').slice(0, 140),
      id: f.id || '',
      title: (f.title || '').slice(0, 60),
      vis: vis(f),
      w: Math.round(f.getBoundingClientRect().width),
      h: Math.round(f.getBoundingClientRect().height)
    };
  });
  var alerts = Array.from(document.querySelectorAll('[role=alert],[aria-live]')).map(function (e) {
    return {
      tag: e.tagName.toLowerCase(),
      xp: xp(e),
      vis: vis(e),
      txt: (e.innerText || '').trim().slice(0, 120)
    };
  });
  var btn = Array.from(document.querySelectorAll('button')).filter(function (b) {
    return /continue|sign up|create/i.test(b.innerText || '');
  }).map(function (b) {
    return {
      txt: (b.innerText || '').trim().slice(0, 40),
      dis: !!b.disabled,
      vis: vis(b),
      xp: xp(b)
    };
  });
  return JSON.stringify({
    url: location.pathname,
    title: document.title.slice(0, 80),
    hits: hits.slice(0, 6),
    iframes: ifr.slice(0, 4),
    alerts: alerts.slice(0, 3),
    buttons: btn.slice(0, 3)
  });
})()
