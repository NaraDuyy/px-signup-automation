"""Generate stealth_driver.py from base_driver.py.

STEALTH_CDP=1  ->  all input goes through CDP (Input.dispatchMouseEvent /
dispatchKeyEvent) via w32cdp.CDPShim, and a per-slot fingerprint is applied
(UA, platform, viewport, timezone, locale, canvas/WebGL noise).
No OS input lock, so many windows can run at once.
"""
import pathlib

HERE = pathlib.Path(__file__).resolve().parent
src = (HERE / "base_driver.py").read_text(encoding="utf-8")

# 1) input layer becomes switchable
old_import = "import win32_input as w32"
new_import = (
    'try:\n'
    '    import win32_input as w32\n'
    '    _OS_INPUT = os.environ.get("STEALTH_CDP", "0") != "1"\n'
    'except Exception:\n'
    '    w32 = None\n'
    '    _OS_INPUT = False\n'
)
assert old_import in src, "import line not found"
src = src.replace(old_import, new_import, 1)

# 2) replace the OS-input setup block with the stealth branch
old_block = '''    # --- OS input layer
    if not w32.find_host_window(f"Roblox Signup (WebView2 host) :{PORT}"):
        print("HOST WINDOW NOT FOUND")
        return 3
    w32.set_scale(ev(ws, "window.innerWidth"))
    w32.focus()
    print(f"OS input ready (scale={w32._scale:.3f})")
'''
new_block = '''    # --- input layer: OS (default) or CDP stealth
    global w32
    if not _OS_INPUT:
        import w32cdp
        w32 = w32cdp.CDPShim(ws, rpc)
        try:
            import fingerprint as _fp
            global _FP_UA
            _FP = _fp.profile(int(os.environ.get("STEALTH_SEED", "1")))
            _fp.apply(ws, rpc, _FP)
            _FP_UA = _FP["ua"]
            print("STEALTH: CDP input + per-window fingerprint applied", flush=True)
        except Exception as e:
            print(f"STEALTH: fingerprint failed {type(e).__name__}", flush=True)
    else:
        if not w32.find_host_window(f"Roblox Signup (WebView2 host) :{PORT}"):
            print("HOST WINDOW NOT FOUND")
            return 3
        w32.set_scale(ev(ws, "window.innerWidth"))
        w32.focus()
        print(f"OS input ready (scale={w32._scale:.3f})")
'''
assert old_block in src, "OS input block not found"
src = src.replace(old_block, new_block, 1)

# 3) the input lock is a no-op in stealth mode (shim returns a dummy lock)
src = src.replace("DRIVER_VERSION = ", 'DRIVER_VERSION = "stealth-1 " + ', 1)

# 4) only the buttons that fire /v2/signup go to the OS broker:
#    Sign Up, Add password, and the final Continue (plus its direct click_at).
old_btn = "    def os_click_btn(regex):\n"
new_btn = ("    def os_click_btn(regex, submit=False):\n"
           "        try:\n"
           "            w32._submit_next = submit\n"
           "        except Exception:\n"
           "            pass\n")
assert old_btn in src, "os_click_btn not found"
src = src.replace(old_btn, new_btn, 1)

submits = [
    ('os_click_btn(f"^{b_gender.lower()}$")', None),                 # never submit
    ('os_click_btn("sign\\\\s*up")', 'os_click_btn("sign\\\\s*up", submit=True)'),
    ('os_click_btn(submit_re := "sign\\\\s*up")',
     'os_click_btn(submit_re := "sign\\\\s*up", submit=True)'),
    ('os_click_btn("add\\\\s*password")', 'os_click_btn("add\\\\s*password", submit=True)'),
    ('ok2 = os_click_btn("\\\\bcontinue\\\\b")',
     'ok2 = os_click_btn("\\\\bcontinue\\\\b", submit=True)'),
    ('                    os_click_btn("\\\\bcontinue\\\\b")',
     '                    os_click_btn("\\\\bcontinue\\\\b", submit=True)'),
    # the direct click on the picked final button must also be an OS submit
    ('                    w32.click_at(target["x"], target["y"])',
     '                    try:\n'
     '                        w32._submit_next = True\n'
     '                    except Exception:\n'
     '                        pass\n'
     '                    w32.click_at(target["x"], target["y"])'),
]
for old, new in submits:
    if new is None:
        continue
    if old in src:
        src = src.replace(old, new)

# 6) submit patience: with provider latency up (mint 46-170s) the PX-gated POST
#    regularly answers later than 30s, so 30s was abandoning attempts that would
#    have succeeded ("no answer" was 34% of failures)
before = src
src = src.replace("wait_cookie_checked(30", "wait_cookie_checked(75")
src = src.replace("wait_cookie(30, quiet=False)", "wait_cookie(75, quiet=False)")
assert src != before, "submit-timeout block not found"
# 7) one UA end-to-end. PX binds _px3 to the UA fingerprint, so minting with the
#    solver's own UA and then flipping to APP_UA at the signup POST re-scores the
#    session exactly when it matters (that is the "puzzle after a good mint").
before = src
src = src.replace('URL, PROXY, "", "PXbf8PROpW")',
                  'URL, PROXY, "", "PXbf8PROpW", user_agent=CHROME_UA)')
src = src.replace('rpc(ws, "Network.setUserAgentOverride", {"userAgent": APP_UA})',
                  'rpc(ws, "Network.setUserAgentOverride", {"userAgent": _FP_UA or CHROME_UA})')
assert src != before, "UA block not found"

# 8) per-window mint check: no keeper pool. Each window mints for its own exit,
#    asks Roblox whether that cookie is accepted from that exit + UA, and if it
#    is rejected it re-mints for THIS window (max 2) or skips before submit.
VERIFY_FN = '''def verify_mint(cookies, proxy, ua):
    """Is the freshly minted _px3 actually accepted from this exit + this UA?"""
    if not cookies:
        return False, "no cookies"
    s = requests.Session()
    for k, v in cookies.items():
        s.cookies.set(k, v, domain=".roblox.com")
    try:
        r = s.get("https://www.roblox.com/camel",
                  headers={"user-agent": ua, "accept-language": "en-US,en;q=0.9"},
                  proxies={"http": proxy, "https": proxy}, timeout=25)
    except Exception as e:
        return False, type(e).__name__
    body = (r.text or "")[:6000].lower()
    bad = (r.status_code in (403, 429) or "captcha-delivery" in body
           or "px-captcha" in body or "press &amp; hold" in body or "px-block" in body)
    return (not bad), r.status_code


'''
assert "_msg_id = 0" in src
src = src.replace("_msg_id = 0", VERIFY_FN + "_msg_id = 0", 1)

old_tail = '''        if not out:
            print("mint failed after retries")
            return 2
        print(f"minted in {time.time()-t0:.1f}s: {sorted(out.get('cookies') or {})}")'''
new_tail = '''        if not out:
            print("mint failed after retries")
            return 2
        ok, why = verify_mint(out.get("cookies") or {}, PROXY, CHROME_UA)
        if not ok:
            print(f"mint check: rejected ({why}) -> minting again for THIS window")
            got = False
            for _ in range(2):
                try:
                    out2 = solve_px(os.environ.get("PX_SOLVER_PROVIDER", "halva,solvehub"),
                                    URL, PROXY, "", "PXbf8PROpW", user_agent=CHROME_UA)
                except Exception as e:
                    print(f"  re-mint failed ({type(e).__name__})")
                    continue
                ok2, why2 = verify_mint(out2.get("cookies") or {}, PROXY, CHROME_UA)
                if ok2:
                    out, got = out2, True
                    print(f"mint check: accepted after re-mint ({why2})")
                    break
                print(f"mint check: still rejected ({why2})")
            if not got:
                print("mint check: giving up on this window before submit")
                return 3
        print(f"minted in {time.time()-t0:.1f}s: {sorted(out.get('cookies') or {})}")'''
assert old_tail in src, "mint tail block not found"
src = src.replace(old_tail, new_tail, 1)

# 5) final-button picker: capture data-testid/aria-label and NEVER fall back to
old_cap = "                      return {t: (b.innerText||'').trim(),\n                              x: Math.round(r.x + r.width/2),"
new_cap = ("                      return {t: (b.innerText||'').trim(),\n"
           "                              d: (b.getAttribute('data-testid')||''),\n"
           "                              a: (b.getAttribute('aria-label')||''),\n"
           "                              x: Math.round(r.x + r.width/2),")
assert old_cap in src, "button capture block not found"
src = src.replace(old_cap, new_cap, 1)

old_pick = '''                target = next((c for c in cands
                               if any(k in (c.get("t") or "").lower()
                                      for k in ("continue", "sign up", "signup", "create"))),
                              cands[-1] if cands else None)'''
new_pick = '''                BAD = ("english", "portugu", "espa", "language", "privacy",
                       "terms", "cookie", "currency", "sign in", "log in")
                target = None
                for c in cands:                       # 1) testid / aria first
                    hay = ((c.get("d") or "") + " " + (c.get("a") or "")).lower()
                    if any(k in hay for k in ("continue", "submit", "signup", "sign-up")):
                        target = c
                        break
                if not target:                        # 2) visible text, no chrome
                    for c in reversed(cands):
                        t = (c.get("t") or "").lower()
                        if any(bad in t for bad in BAD):
                            continue
                        if any(k in t for k in ("continue", "sign up", "signup", "create")):
                            target = c
                            break
                # 3) otherwise fall through to the text-based os_click_btn below'''
assert old_pick in src, "picker block not found"
src = src.replace(old_pick, new_pick, 1)

out = HERE / "stealth_driver.py"
out.write_text(src, encoding="utf-8")
print("wrote", out, len(src.splitlines()), "lines")
