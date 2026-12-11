"""WebView2 driver v11 -- full OS-level input edition.

The account that succeeded (SunnyFalcon4525) proved the rule: PerimeterX
accepts real Win32 input and refuses synthetic CDP input. From now on:
  - CDP is used ONLY to READ state (rects, values, buttons) and manage
    network (UA override, cookies, interception).
  - EVERY mouse move, click and keystroke goes through win32_input
    (SendInput -> real OS input queue), with human pacing and jitter.
"""

import json
import os
import pathlib
import random
import string
import sys
import time

try:                              # page text can contain glyphs cp1252 lacks (▼ …)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

_r = random

import requests
import websocket

import win32_input as w32
from px_solver import load_env, solve_px

load_env()

PORT = int(os.environ.get("WV2_PORT", "9225"))
DRIVER_VERSION = "2026-11-18 d"   # printed on start so a log proves which code ran
URL = "https://www.roblox.com/createaccount"
try:
    import proxy_config
    PROXY = proxy_config.url()
except Exception:
    PROXY = os.environ.get("WV2_PROXY", "")
_FP_UA = ""      # the UA this window committed to at session start
CHROME_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
             "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
APP_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
          "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36 Edg/157.0.0.0 "
          "RobloxNewBrowser Roblox/WinInetRobloxApp/0.747.0.7471481 "
          "(GlobalDist; RobloxDirectDownload) GAMEPADNAVIGATION")

_msg_id = 0
_WS = None


def _reconnect():
    """Re-attach to the page target after a websocket failure."""
    global _WS
    try:
        targets = requests.get(f"http://127.0.0.1:{PORT}/json/list",
                               timeout=5).json()
        page = next(t for t in targets if t.get("type") == "page")
        _WS = websocket.create_connection(page["webSocketDebuggerUrl"],
                                          timeout=10)
        return True
    except Exception:
        return False


def reopen_tab(ws_old=None):
    """Half-loaded shell / error page with no inputs: a reload often re-serves
    the same shell, so open a NEW TAB on the same URL and attach to it."""
    global _WS
    try:
        r = rpc(ws_old, "Target.createTarget", {"url": URL})
        tid = r.get("targetId")
    except Exception as e:
        print(f"  reopen: createTarget failed ({type(e).__name__})")
        return False
    time.sleep(3)
    try:
        targets = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=5).json()
        pages = [t for t in targets if t.get("type") == "page"]
        if not pages:
            return False
        page = next((t for t in pages if t.get("id") == tid), pages[-1])
        try:
            _WS.close()
        except Exception:
            pass
        _WS = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=10)
        print(f"  reopen: attached to new tab {page.get('id','?')[:8]} -> {page.get('url','')[:60]}")
        return True
    except Exception as e:
        print(f"  reopen: attach failed ({type(e).__name__})")
        return False


def rpc(ws, method, params=None, timeout=60):
    global _msg_id, _WS
    if _WS is None:
        _WS = ws
    for attempt in range(3):
        try:
            _WS.settimeout(timeout)
            _msg_id += 1
            _WS.send(json.dumps({"id": _msg_id, "method": method,
                                 "params": params or {}}))
            while True:
                msg = json.loads(_WS.recv())
                if msg.get("id") == _msg_id:
                    if "error" in msg:
                        raise RuntimeError(msg["error"].get("message",
                                                            str(msg["error"])))
                    return msg.get("result", {})
                if msg.get("id") is None and msg.get("method"):
                    continue
        except RuntimeError:
            raise
        except Exception:
            # websocket died or timed out: re-attach and retry the call
            if attempt >= 2:
                raise SystemExit("CDP DEAD: engine gone, aborting run")
            time.sleep(1)
            if not _reconnect():
                raise SystemExit("CDP DEAD: engine gone, aborting run")
    return {}


def ev(ws, expr):
    r = rpc(ws, "Runtime.evaluate",
            {"expression": expr, "returnByValue": True, "awaitPromise": True})
    if r.get("exceptionDetails"):
        # page navigated mid-evaluate or the JS threw: treat as "no value"
        # instead of killing the whole run
        return None
    return r.get("result", {}).get("value")


INTERCEPT = r"""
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
}
'instrumented'
"""

CENTER = r"""
(() => {
  const e = {EXPR};
  if (!e) return null;
  e.scrollIntoView({block:'center'});
  const b = e.getBoundingClientRect();
  return {x: Math.round(b.x + b.width/2), y: Math.round(b.y + b.height/2)};
})()
"""


def gate_allows_mint():
    """Cost guard: never pay for a token the server will not accept.

    stealth_driver writes px_decisions.jsonl when it classifies a refusal. PX
    answers a blocked origin with mode=CAPTCHA_MODE_INVALID and eligibleMethods=[];
    there is no puzzle, so a purchased solve is 100% waste and the only effect is
    burning money plus the hold timeout. If none of the recent refusals offered a
    solvable challenge, skip the mint and let the exit reputation stand alone.
    """
    try:
        p = pathlib.Path("px_decisions.jsonl")
        if not p.exists():
            return True
        rows = [json.loads(l) for l in p.read_text(encoding="utf-8").splitlines()[-20:] if l.strip()]
    except Exception:
        return True
    if not rows or any(r.get("solvable") is True for r in rows):
        return True
    k = rows[-1].get("kind") or "unknown"
    print(f"MINT GATED: last {len(rows)} refusals were {k} "
          f"(no solvable challenge) -> $0 spend, not minting")
    return False


def main():
    print(f"driver {DRIVER_VERSION}", flush=True)
    DIRECT = not PROXY
    if DIRECT:
        print("DIRECT mode (home connection): no proxy, no minted cookies")

    out = {}
    pre = os.environ.get("PX_COOKIES_FILE", "")
    if pre and pathlib.Path(pre).exists():
        out = {"cookies": json.loads(pathlib.Path(pre).read_text(encoding="utf-8"))}
        print(f"using pre-minted cookies from {pre}: "
              f"{sorted(out.get('cookies') or {})}")
    if os.environ.get("PX_NO_MINT"):
        print("NO-MINT mode: relying on the exit's reputation (residential IP)")
        out = {}
    if (not DIRECT and not out and not os.environ.get("PX_NO_MINT")
            and (not os.environ.get("PX_MINT_GATED") or gate_allows_mint())):
        print("minting the _px3 set ...")
        t0 = time.time()
        for _ in range(3):
            try:
                out = solve_px(
                    os.environ.get("PX_SOLVER_PROVIDER", "halva,solvehub"),
                    URL, PROXY, "", "PXbf8PROpW")
                break
            except Exception as e:
                print(f"  mint attempt failed ({type(e).__name__}), retrying ...")
                time.sleep(3)
        if not out:
            print("mint failed after retries")
            return 2
        print(f"minted in {time.time()-t0:.1f}s: {sorted(out.get('cookies') or {})}")

    targets = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=5).json()
    page = next(t for t in targets if t.get("type") == "page")
    ws = websocket.create_connection(page["webSocketDebuggerUrl"])
    print(f"attached: {page['title']}")

    # --- network layer (CDP): Chrome UA to render the form, cookies, intercept
    rpc(ws, "Network.setUserAgentOverride", {"userAgent": CHROME_UA})
    rpc(ws, "Network.setExtraHTTPHeaders",
        {"headers": {"Accept-Language": "en-US,en;q=0.9"}})
    try:
        ev(ws, f"location.href = '{URL}'; 'go'")
    except Exception:
        pass
    # Wait for the form and NORMALISE the ids: the classic and wizard builds, and
    # the French/US variants, ship different ids for the same inputs. Everything
    # downstream talks to #signup-username / #signup-password, so map whatever the
    # page actually has onto those ids once, here.
    NORMALISE = """
(() => {
  const pick = (sels) => sels.map(s => document.querySelector(s)).find(Boolean) || null;
  const wasClassic = !!document.querySelector('#signup-password');
  const v2 = !!document.querySelector('#signup-v2-password');
  const u = pick(["#signup-username", "input[name='username']", "input[id*='username']",
                  "input[autocomplete='username']"]);
  if (u && u.id !== 'signup-username') u.id = 'signup-username';
  const p = pick(["#signup-password", "#signup-v2-password", "input[type='password']",
                  "input[id*='password']"]);
  if (p && !v2 && p.id !== 'signup-password') p.id = 'signup-password';
  return JSON.stringify({u: !!u, p: !!p, uid: u ? u.id : null, pid: p ? p.id : null,
                         classic: wasClassic, v2: v2,
                         rs: document.readyState, inputs: document.querySelectorAll('input').length});
})()
"""
    rendered = False
    last = ""
    classic_hint = None
    for i in range(120):
        time.sleep(1)
        try:
            last = ev(ws, NORMALISE) or ""
        except Exception:
            last = ""
        if last.startswith("{") and '"u":true' in last.replace(" ", ""):
            rendered = True
            break
        # a heavy page behind a residential exit can sit in 'loading' for a long
        # time; nudge it rather than waiting out the whole window
        if i in (35, 70, 95) and 'inputs":0' in last.replace(" ", ""):
            print(f"  page still loading at t+{i}s -> reload", flush=True)
            try:
                ev(ws, "location.reload(); 'reload'")
            except Exception:
                pass
    if not rendered:
        print(f"form did not render | probe={last[:120]}")
        # the error shell has no fields to type into; reloading re-serves the
        # same shell, so open a NEW TAB on the same URL and wait again
        if reopen_tab(ws):
            print("  waiting for the form in the new tab", flush=True)
            for _i in range(75):
                time.sleep(1)
                try:
                    last = ev(ws, NORMALISE) or ""
                except Exception:
                    last = ""
                if last.startswith("{") and '"u":true' in last.replace(" ", ""):
                    rendered = True
                    break
    if not rendered:
        print(f"form did not render after reopen | probe={last[:120]}")
        return 1
    import json as _json
    try:
        classic_hint = bool(_json.loads(last).get("classic"))
    except Exception:
        classic_hint = None
    print(f"signup form rendered under Chrome UA | {last[:100]}")

    if not DIRECT:
        want = list((out.get("cookies") or {}).keys())
        for name, value in (out.get("cookies") or {}).items():
            rpc(ws, "Network.setCookie",
                {"name": name, "value": value, "domain": ".roblox.com",
                 "path": "/"})
        # Read the jar back: setCookie's own reply is not enough, and the old
        # "planted" line printed whether or not anything landed.
        try:
            jar = rpc(ws, "Network.getCookies", {"urls": [URL]}) or {}
            have = {c.get("name") for c in (jar.get("cookies") or [])}
            miss = [n for n in want if n not in have]
            print(f"planted the minted cookie set | verified={len(want)-len(miss)}/{len(want)}"
                  f" | missing={','.join(miss) or 'none'}")
            if miss:
                print("PLANT INCOMPLETE: solver cookies did not reach the browser jar")
        except Exception as _e:
            print(f"planted the minted cookie set | verify failed {type(_e).__name__}: {str(_e)[:80]}")
    ev(ws, INTERCEPT)

    # --- OS input layer
    if not w32.find_host_window(f"Roblox Signup (WebView2 host) :{PORT}"):
        print("HOST WINDOW NOT FOUND")
        return 3
    w32.set_scale(ev(ws, "window.innerWidth"))
    w32.focus()
    print(f"OS input ready (scale={w32._scale:.3f})")

    # only one instance may drive the keyboard/mouse at a time; the others keep
    # booting / minting / loading while they wait for this lock
    _lock = w32.acquire_input_lock(timeout=900)
    if _lock is None:
        print("could not acquire the input lock; aborting this window")
        return 4
    import atexit
    atexit.register(w32.release_input_lock)
    print("input lock acquired")

    def os_rect(expr):
        return ev(ws, CENTER.replace("{EXPR}", expr))

    def os_click_expr(expr):
        if not w32.focus():             # verify we really own the foreground
            time.sleep(0.5)
            w32.focus()
        r = os_rect(expr)
        if not r:
            return False
        w32.click_at(r["x"], r["y"])
        return True

    def os_click_text(text):
        esc = text.replace("'", "\\'")
        r = os_rect(f"""
          Array.from(document.querySelectorAll('*'))
            .filter(e => e.offsetParent !== null && e.children.length === 0
                      && (e.textContent || '').trim() === '{esc}')
            .pop()
        """)
        if not r:
            return False
        w32.click_at(r["x"], r["y"])
        return True

    def os_click_btn(regex):
        # note: buttons inside a fixed-position wizard overlay have offsetParent
        # === null, so test real geometry instead of the offsetParent flag
        return os_click_expr(f"""
            (() => {{
              const shown = e => {{ const b = e.getBoundingClientRect();
                                   return b.width > 0 && b.height > 0; }};
              return Array.from(document.querySelectorAll('button,[role=button]'))
                .filter(b => shown(b) && !b.disabled
                         && b.getAttribute('aria-disabled') !== 'true')
                .find(b => /{regex}/i.test(((b.innerText||'').trim()) + ' '
                                           + (b.getAttribute('aria-label')||'')));
            }})()
        """)

    # --- randomly unique identity per signup (env can override any field)
    # --- identity lexicons -------------------------------------------------
    # The old formula was 30 adjectives x 30 nouns x 6 digits. With 107k accounts
    # every pair appeared ~120 times and every name had the same shape, which is
    # not a population you can sample from a real signup flow. The sample set of
    # real handles is: bare words, transliterated first names, 1-4 digit
    # suffixes, keyboard mash, underscores, and the occasional ALLCAPS.
    FIRST = [
        # Slavic / RU transliterations
        "Danil", "Danila", "Serega", "Sergey", "Maks", "Maksim", "Nikita", "Artem",
        "Artyom", "Egor", "Kirill", "Dima", "Dmitry", "Vanya", "Ivan", "Kolya",
        "Nikolay", "Sasha", "Pasha", "Pavel", "Roma", "Roman", "Slava", "Vyacheslav",
        "Timur", "Ruslan", "Ilya", "Stepan", "Vadim", "Denis", "Anton", "Andrey",
        "Alexey", "Aleksey", "Mikhail", "Oleg", "Igor", "Yuri", "Boris", "Gleb",
        "Lev", "Matvey", "Arseniy", "Georgiy", "Grigory", "Konstantin", "Vladimir",
        "Vasily", "Fedor", "Taras", "Bogdan", "Zakhar", "Rodion", "Savva",
        "Miroslav", "Yaroslav", "Svyatoslav", "Vlad", "Stanislav", "Valera",
        "Valentin", "Vitaly", "Arkady", "Eduard", "Rinat", "Marat", "Rustam",
        "Zhenya", "Evgeny", "Semyon", "Trofim", "Prokhor", "German",
        # English / international
        "Jack", "Liam", "Noah", "Ethan", "Mason", "Lucas", "Oliver", "Elijah",
        "James", "Benjamin", "Henry", "Alexander", "Daniel", "Matthew", "Samuel",
        "David", "Joseph", "Carter", "Owen", "Wyatt", "John", "Luke", "Jayden",
        "Dylan", "Grayson", "Leo", "Isaac", "Gabriel", "Julian", "Mateo",
        "Anthony", "Jaxon", "Lincoln", "Joshua", "Christopher", "Andrew",
        "Theodore", "Caleb", "Ryan", "Asher", "Nathan", "Thomas", "Marcus",
        "Felix", "Oscar", "Hugo", "Milo", "Arlo", "Ezra", "Silas", "Jasper",
        # female
        "Anna", "Maria", "Sofia", "Anastasia", "Daria", "Polina", "Alina",
        "Ksenia", "Vera", "Nadezhda", "Olga", "Elena", "Irina", "Svetlana",
        "Tatyana", "Yulia", "Natalia", "Ekaterina", "Viktoria", "Milana",
        "Arina", "Varvara", "Vasilisa", "Ulyana", "Zlata", "Eva", "Mia", "Emma",
        "Olivia", "Ava", "Sophia", "Isabella", "Charlotte", "Amelia", "Harper",
        "Evelyn", "Abigail", "Emily", "Ella", "Liz", "Elizabeth", "Camila",
        "Luna", "Scarlett", "Aria", "Chloe", "Penelope", "Layla", "Mila",
        "Nora", "Hazel", "Lily", "Ellie", "Violet", "Aurora", "Stella",
        "Vanessa", "Melissa", "Veronika", "Kristina", "Marina", "Larisa",
    ]
    WORD = [
        "Shop", "Store", "Boost", "Market", "Trade", "Seller", "Buyer", "Accs",
        "Account", "Games", "Play", "Farm", "Drop", "Skin", "Skins", "Crate",
        "Sword", "Blade", "Gun", "Shot", "Snipe", "Beast", "Fire", "Storm",
        "Ice", "Night", "Dark", "Light", "Shadow", "Ghost", "Wolf", "Bear",
        "Fox", "Lion", "Crow", "Raven", "Hawk", "Shark", "Snake", "Viper",
        "Dragon", "Knight", "King", "Queen", "Lord", "Boss", "Chief", "Master",
        "Legend", "Hero", "Titan", "Comet", "Star", "Moon", "Sky", "Cloud",
        "Rain", "Snow", "Wind", "Stone", "Iron", "Steel", "Gold", "Silver",
        "Coin", "Cash", "Clash", "Rush", "Flash", "Blaze", "Frost", "Spark",
        "Bullet", "Rocket", "Turbo", "Nitro", "Pixel", "Cyber", "Retro", "Neon",
        "Vibe", "Wave", "Beat", "Sound", "Music", "Dance", "Craft",
        "Build", "Block", "Cube", "Portal", "Quest", "Raid", "Loot", "Chest",
        "Key", "Gate", "Path", "Ride", "Car", "Moto", "Speed", "Drift", "Race",
        "Track", "Street", "City", "Home", "Base", "Camp", "Nest", "Cave",
        "Rock", "Peak", "Hill", "Vale", "Bay", "Cove", "Reef", "Tide", "Surf",
        "Sail", "Ship", "Boat", "Port", "Bridge", "Tower", "Wall", "Fort",
        "Throne", "Crown", "Gem", "Ruby", "Opal", "Jade", "Onyx", "Pearl",
        "Amber", "Crystal", "Prism", "Glass", "Mirror", "Steam", "Echo",
        "Signal", "Static", "Pulse", "Flux", "Orbit", "Nova", "Apex",
        "Prime", "Core", "Vault", "Cache", "Link", "Node", "Grid", "Mesh",
        "Havoc", "Fury", "Rage", "Calm", "Zen", "Aura", "Soul", "Mind",
        "Dream", "Idea", "Logic", "Math", "Code", "Byte", "Chip", "Wire",
    ]
    _MASH_V = "aeiouy"
    _MASH_C = "bcdfghjklmnpqrstvwxz"

    def _mash(n=None):
        """Keyboard-mash handle: consonant-heavy, occasional caps and underscore."""
        n = n or _r.randint(5, 10)
        out = []
        for i in range(n):
            src = _MASH_C if (i % 2 == 0 and _r.random() < 0.75) else _MASH_V
            ch = _r.choice(src)
            if _r.random() < 0.12:
                ch = ch.upper()
            out.append(ch)
        if _r.random() < 0.15 and len(out) > 3:
            out.insert(_r.randint(1, len(out) - 1), "_")
        return "".join(out)

    def rand_password(min_len=9):
        """Varied password shapes. A fixed 12-char letters+digits+symbol string is
        itself a signature, and Roblox password rules only need length."""
        import string as _s
        style = _r.choices(["alnum", "worddigits", "wordsym", "randsym", "capsdigits"],
                           [32, 26, 20, 14, 8])[0]
        if style == "alnum":
            n = _r.randint(9, 14)
            core = [_r.choice(_s.ascii_letters), _r.choice(_s.digits)]
            core += [_r.choice(_s.ascii_letters + _s.digits) for _ in range(n - 2)]
            _r.shuffle(core)
            pw = "".join(core)
        elif style == "worddigits":
            pw = _r.choice(WORD).lower() + str(_r.randint(100, 9999))
        elif style == "wordsym":
            pw = (_r.choice(WORD) + _r.choice(["!", "@", "#", "_", "."]) +
                  str(_r.randint(100, 9999)))
        elif style == "randsym":
            n = _r.randint(10, 15)
            core = [_r.choice(_s.ascii_letters), _r.choice(_s.digits),
                    _r.choice("!@#$%^&*")]
            core += [_r.choice(_s.ascii_letters + _s.digits) for _ in range(n - 3)]
            _r.shuffle(core)
            pw = "".join(core)
        else:
            pw = _r.choice(WORD).upper() + str(_r.randint(100, 9999))
        # Roblox needs >= 8; a short "Word12" would be rejected at the password step
        while len(pw) < max(8, min_len):
            pw += _r.choice(_s.digits)
        return pw[:20]

    MONTHS = ["January", "February", "March", "April", "May", "June", "July",
              "August", "September", "October", "November", "December"]
    b_month = os.environ.get("SIGNUP_MONTH") or _r.choice(MONTHS)
    b_day = os.environ.get("SIGNUP_DAY") or f"{_r.randint(1, 28):02d}"
    b_year = os.environ.get("SIGNUP_YEAR") or str(_r.randint(1990, 2005))

    # --- name pre-check: ask Roblox's own validator BEFORE typing, so a window
    # is not spent on a name that is already taken or not allowed. Only for
    # generated names (SIGNUP_USER bypasses it). Fails OPEN, always.
    def _name_ok(nm):
        """(ok, why). Any error/timeout/non-200/odd body -> accept and go on.
        A network exception (SSLError, ConnectionError, Timeout...) is retried ONCE after a
        short pause; an HTTP status is never retried."""
        try:
            import datetime as _dt
            bd = _dt.datetime.strptime(
                f"{b_month} {b_day} {b_year}", "%B %d %Y").strftime(
                    "%Y-%m-%dT00:00:00.000Z")
        except Exception as exc:
            return True, type(exc).__name__
        why = "error"
        for _try in range(2):
            try:
                _sess = requests.Session()
                _sess.trust_env = False          # ignore any phantom system proxy
                r = _sess.get("https://auth.roblox.com/v1/usernames/validate",
                              params={"Username": nm, "Birthday": bd,
                                      "Context": "Signup"}, timeout=6)
                if r.status_code != 200:
                    return True, f"http {r.status_code}"
                code = r.json().get("code")
                if not isinstance(code, int):
                    return True, "no code"
                return code == 0, f"code {code}"
            except Exception as exc:
                why = type(exc).__name__
                if _try == 0:
                    time.sleep(1.0)
        return True, why

    # --- name templates ------------------------------------------------------
    # Real populations are dominated by a few shapes. Weights follow the sample
    # set: name+digits and word+word are most common, keyboard mash is a real
    # minority (~12%), underscores ~8%, ALLCAPS and all-lowercase ~7% each.
    # Roblox usernames allow A-Z a-z 0-9 _ only (3-20 chars) - no hyphens, which
    # is why the sample's hyphenated handles are display names, not usernames.
    _BAD_DIGITS = ("69", "420", "911", "187", "1488", "0764", "14835")

    def _digits(k=None):
        # Short suffixes are exhausted: "Georgiy789" and "GunShot7788" both come
        # back code 1 (already in use) on Roblox today, and an attempt that burns
        # its pre-checks ends up submitting a taken name, which the form rejects.
        # Real accounts in the sample carry 4-9 digit suffixes (Agress262727,
        # Nikita24141344, Sanek282828388382), so bias long and sometimes mix a
        # letter in, which multiplies the space for the same look.
        k = k or _r.choices([2, 3, 4, 5, 6, 7], [1, 2, 4, 4, 3, 2])[0]
        while True:
            s = "".join(_r.choice("0123456789") for _ in range(k))
            if s[0] == "0":
                continue
            if any(b in s for b in _BAD_DIGITS):
                continue
            if _r.random() < 0.22:
                s += _r.choice(string.ascii_lowercase)
            return s

    def _gen_name(attempt=0):
        for _ in range(40):
            if attempt >= 3:
                # After a few rejections the human-shaped space is clearly
                # contested, so switch to shapes that are still free.
                style = _r.choices(["mash", "word", "name"], [60, 25, 15])[0]
            else:
                style = _r.choices(
                    ["name", "ww", "word", "nameword", "mash", "under", "wwd",
                     "caps", "lower"],
                    [18, 14, 14, 12, 12, 8, 8, 7, 7])[0]
            f = _r.choice(FIRST)
            w1, w2 = _r.choice(WORD), _r.choice(WORD)
            if style == "name":
                nm = f + _digits()
            elif style == "ww":
                if w1 == w2:
                    continue
                nm = w1 + w2
            elif style == "word":
                nm = w1 + _digits()
            elif style == "nameword":
                nm = f + w2
            elif style == "mash":
                nm = _mash()
            elif style == "under":
                nm = _r.choice([f, w1]) + "_" + _r.choice([w2, _digits()])
            elif style == "wwd":
                nm = w1 + w2 + _digits(2)
            elif style == "caps":
                nm = (w1 + w2).upper()[:16] + _digits(2)
            else:
                nm = (w1.lower() + w2.lower())[:14] + _digits()
            nm = nm.strip("_")
            if not (3 <= len(nm) <= 20):
                continue
            if "__" in nm or nm[0].isdigit():
                continue
            if not all(c.isalnum() or c == "_" for c in nm):
                continue
            if any(b in nm for b in _BAD_DIGITS):
                continue
            return nm
        return _r.choice(FIRST) + _digits(4)

    user = os.environ.get("SIGNUP_USER") or ""
    if not user:
        user = _gen_name()
        _codes, _skip = [], None
        for _ in range(8):
            _ok, _why = _name_ok(user)
            if _ok:
                if _why != "code 0":
                    _skip = _why
                break
            _codes.append(_why.replace("code ", ""))
            user = _gen_name(len(_codes))
        if _codes:
            print(f"name pre-check: replaced {len(_codes)} name(s) "
                  f"(codes {', '.join(_codes)})")
        elif _skip:
            print(f"name pre-check: skipped ({_skip})")
        else:
            print("name pre-check: replaced 0 name(s) (valid first try)")

    pwd = os.environ.get("SIGNUP_PASSWORD") or rand_password()
    b_gender = os.environ.get("SIGNUP_GENDER") or _r.choice(["Male", "Female"])
    print(f"identity: {user} / pwd {len(pwd)} chars / "
          f"{b_month} {b_day} {b_year} / {b_gender}")

    def cookie_now():
        try:
            c = rpc(ws, "Network.getCookies",
                    {"urls": ["https://www.roblox.com/"]}).get("cookies", [])
            return next((ck["value"] for ck in c
                         if ck["name"] == ".ROBLOSECURITY"), None)
        except Exception:
            return None

    def wait_cookie(secs, quiet=True):
        rob = None
        for i in range(max(1, secs // 2)):
            time.sleep(2)
            rob = cookie_now()
            if rob:
                if not quiet:
                    print(f"    cookie landed at t+{(i+1)*2}s")
                return rob
        return None

    _seen_bs = set()

    def note_blockscript():
        """PX hands a solver nothing to work with unless it serves a real block page.

        A block page loads captcha.px-cdn.net/.../captcha.js?a=&u=&v=&m=&b=&h=, and
        b/h are signed over the blocked request. We normally get the challenge widget
        and a JSON refusal instead, so a hit here means the door changed and the
        hold-specific solver becomes aimable at our session.
        """
        try:
            urls = ev(ws, """(function(){try{
              return performance.getEntriesByType('resource').map(function(e){return e.name})
                .filter(function(n){return n.indexOf('captcha.px-cdn.net')>=0}).slice(0,3);
            }catch(e){return []}})()""") or []
        except Exception:
            return
        for u in urls:
            if not u or u in _seen_bs:
                continue
            _seen_bs.add(u)
            print(f"    BLOCK_PAGE captured blockScript={u[:180]}", flush=True)
            try:
                with open("px_blockpages.jsonl", "a", encoding="utf-8") as f:
                    f.write(json.dumps({"ts": time.time(), "url": u, "src": "perf"}) + "\n")
            except Exception:
                pass

    def refusal_kind():
        """Read-only look at the page: 'puzzle', 'unknown_error' or ''."""
        try:
          kind = ev(ws, """(function(){
          var t = ((document.body && document.body.innerText) || '').toLowerCase();
          if (t.indexOf('unknown error occurred') >= 0) return 'unknown_error';
          if (t.indexOf('start puzzle') >= 0
              || t.indexOf('solve this challenge') >= 0) return 'puzzle';
          var v = Array.from(document.querySelectorAll('iframe')).filter(function(f){
            var r = f.getBoundingClientRect();
            if (r.width <= 10 || r.height <= 10) return false;
            var st = getComputedStyle(f);
            return !(st.display === 'none' || st.visibility === 'hidden');
          }).map(function(f){ return (f.src || '') + ' ' + (f.title || ''); })
            .join(' ').toLowerCase();
          if (/arkose|captcha|funcaptcha/.test(v)) return 'puzzle';
          return '';
        })()""") or ""
        except Exception:
            # a protocol error while the page navigates (e.g. after a successful
            # signup) must not kill the attempt: treat it as "no refusal seen"
            return ""
        if kind:
            note_blockscript()
        return kind

    def _hung():
        """Read-only: the form is still up but no visible submit button is enabled
        (greyed out, or replaced by a spinner) = Roblox never answered the click."""
        try:
            return bool(ev(ws, """(function(){
              if (!document.getElementById('signup-username')) return false;
              var b = Array.from(document.querySelectorAll('button')).filter(function(x){
                return x.offsetParent !== null
                    && /sign\\s*up|continue|add password|create|next|submit/i.test(x.innerText || '');
              });
              return !b.some(function(x){ return !x.disabled; });
            })()"""))
        except Exception:
            return False

    def wait_cookie_checked(secs, t0):
        """Cookie the moment it lands; or (None, kind) if Roblox refuses us."""
        for _ in range(max(1, secs // 2)):
            time.sleep(2)
            rob = cookie_now()
            if rob:
                return rob, ""
            _k = refusal_kind()
            if _k:
                return None, _k
        return None, ""

    def save_account(rob):
        print("\n.ROBLOSECURITY PRESENT -- ACCOUNT CREATED")
        open("rob_cookie.txt", "w").write(rob)
        with open("created.txt", "a", encoding="utf-8") as f:
            f.write(f"{user}:{pwd}:{rob}\n")   # raw cookie, no prefix
        print(f"saved {user} to created.txt")

    classic = classic_hint if classic_hint is not None else ev(
        ws, "!!document.getElementById('signup-password')")
    print(f"build: {'classic' if classic else 'wizard'}")

    def select_shown(sid):
        try:
            return ev(ws, f"""
                (() => {{
                  const host = document.getElementById('{sid}');
                  if (!host) return '?';
                  if (host.tagName === 'SELECT' && host.selectedOptions[0])
                    return host.selectedOptions[0].text;
                  const btn = host.querySelector('button[role=combobox], button');
                  const t = (btn ? btn.innerText : host.innerText) || '';
                  return t.replace(/\\u001f/g, '').trim().split('\\n')[0].slice(0,20);
                }})()
            """)
        except Exception:
            return '?'

    # 1) birthday
    # the wizard renders the form progressively: wait for the birthday widget
    for _w in range(25):
        if ev(ws, "!!document.getElementById('MonthDropdown')"):
            break
        time.sleep(1)
    else:
        print("  birthday widget never appeared")

    if classic:
        # NATIVE <select>: OS click + typeahead + Enter, then VERIFY; retry with
        # a single first-letter keypress; final fallback = native setter (the
        # submit itself stays OS-level, which is what PX scores).
        def classic_select(sid, want_text, want_value):
            val = None
            for mode in ("type", "key", "js"):
                if mode in ("type", "key"):
                    try:
                        if not os_click_expr(f"document.getElementById('{sid}')"):
                            return "no-trigger"
                    except Exception as e:
                        print(f"    {sid}: click error {type(e).__name__}, retrying")
                        time.sleep(1)
                        continue
                    w32.pause("short")
                    if mode == "type":
                        w32.type_text(want_text)
                    else:
                        w32.type_text(want_text[0])
                    w32.press_key(w32.VK_RETURN)
                    w32.pause("short")
                else:
                    ev(ws, f"""
                        (() => {{
                          const s = document.getElementById('{sid}');
                          const set = Object.getOwnPropertyDescriptor(
                              HTMLSelectElement.prototype, 'value').set;
                          set.call(s, '{want_value}');
                          s.dispatchEvent(new Event('change', {{bubbles:true}}));
                          return s.value;
                        }})()
                    """)
                    w32.pause("short")
                val = str(ev(ws, f"document.getElementById('{sid}').value"))
                if val == want_value:
                    return f"{mode} -> {select_shown(sid)!r}"
                w32.press_key(27)
                time.sleep(0.3)
            return f"FAILED (value={val!r}, shows {select_shown(sid)!r})"

        print(f"  MonthDropdown <- {b_month}: "
              f"{classic_select('MonthDropdown', b_month, b_month[:3])}")
        print(f"  DayDropdown <- {b_day}: "
              f"{classic_select('DayDropdown', b_day, b_day)}")
        print(f"  YearDropdown <- {b_year}: "
              f"{classic_select('YearDropdown', b_year, b_year)}")
    else:
        # Radix dropdown: click trigger, then POLL for the option leaf (the
        # portal can take a beat) and click it; retry the whole pick up to 3x.
        def pick_wizard(trig, want):
            # the widget is a DIV wrapping BUTTON[role=combobox]; click the button,
            # then the option leaves appear (their text may carry a U+001F marker)
            trigger_js = (f"(document.querySelector('#{trig} button[role=combobox]')"
                          f" || document.getElementById('{trig}'))")
            for attempt in range(4):
                ok_click = False
                for _w in range(10):                 # trigger may still render
                    ok_click = os_click_expr(trigger_js)
                    if ok_click:
                        break
                    time.sleep(1)
                if not ok_click:
                    continue
                for _ in range(8):
                    time.sleep(0.5)
                    r = os_rect(f"""
                      (() => {{
                        const want = '{want}'.toLowerCase();
                        const clean = s => (s || '').replace(/\\u001f/g, '').trim().toLowerCase();
                        const shown = e => {{
                          const b = e.getBoundingClientRect();
                          return b.width > 0 && b.height > 0;   // offsetParent is null in portals
                        }};
                        const cands = Array.from(document.querySelectorAll(
                            '[role=option], [role=menuitem], div, li, span'))
                          .filter(e => shown(e) && e.children.length === 0
                                    && clean(e.textContent) === want);
                        return cands[cands.length - 1] || null;
                      }})()
                    """)
                    if r:
                        w32.click_at(r["x"], r["y"])
                        break
                time.sleep(0.5)
                if want.lower() in str(select_shown(trig)).lower():
                    return f"picked (shows {select_shown(trig)!r})"
                w32.press_key(27)  # Esc closes a stray popup before retrying
                time.sleep(0.3)
            return f"FAILED (shows {select_shown(trig)!r})"

        for trig, want in (("MonthDropdown", b_month), ("DayDropdown", b_day),
                           ("YearDropdown", b_year)):
            print(f"  {trig} <- {want}: {pick_wizard(trig, want)}")
        w32.press_key(27)          # make sure no option portal is left open
        w32.pause("short")
    w32.pause("medium")

    # 2) username -- OS click, select-all, OS type (retry: the first click can
    # land while the page is still laying out, leaving the field unfocused)
    uval = ""
    for attempt in range(3):
        os_click_expr("document.getElementById('signup-username')")
        w32.pause("short")
        w32.ctrl_a()
        w32.press_key(w32.VK_BACK)
        w32.type_text(user)
        w32.pause("short")
        uval = ev(ws, "document.getElementById('signup-username').value") or ""
        if uval:
            break
        print(f"  username attempt {attempt+1}: empty, retrying")
    print(f"username typed: {uval}")

    # 3) gender -- OS click on the random gender's control
    g = (os_click_btn(f"^{b_gender.lower()}$")
         or os_click_expr(f"""
            Array.from(document.querySelectorAll('[role=radio],input[type=radio],label,div,span'))
              .find(e => e.offsetParent !== null && e.children.length === 0
                      && /^{b_gender}$/i.test(((e.innerText||'').trim()) + ' '
                                              + (e.getAttribute('aria-label')||'')))
         """))
    print(f"gender {b_gender}: {'clicked' if g else 'not found'}")
    if not g:
        print("  buttons on page: " + str(ev(ws, """
            JSON.stringify(Array.from(document.querySelectorAll('button'))
              .map(b => (b.innerText||'').trim()).filter(Boolean))
        """)))
    w32.pause("medium")

    if classic:
        # 4-classic) password (OS), flip UA, Sign Up (OS) -- cookie checked
        # after EVERY final-step action (creation can land mid-pipeline)
        plen = 0
        for attempt in range(2):
            os_click_expr("document.getElementById('signup-password')")
            w32.pause("short")
            w32.ctrl_a()
            w32.press_key(w32.VK_BACK)
            w32.type_text(pwd)
            w32.pause("short")
            plen = ev(ws, "document.getElementById('signup-password').value.length") or 0
            if plen:
                break
            print(f"  password attempt {attempt+1}: still {plen} chars, retrying")
        print(f"password typed: {plen} chars")
        if not plen:
            print("  password field stayed empty; abandoning this window")
            return 3
        rob = wait_cookie(6)
        if rob:
            save_account(rob)
            return 0
        # capture the submit button BEFORE the UA flip: the app-UA page is a stub,
        # so the element (and its rect) is gone the moment we switch identity
        submit_expr = ("Array.from(document.querySelectorAll('button'))"
                       ".find(b => /^sign\\s*up$/i.test((b.innerText||'').trim()))")
        submit_rect = os_rect(submit_expr)
        rpc(ws, "Network.setUserAgentOverride", {"userAgent": APP_UA})
        print("UA flipped to the Roblox app identity")
        w32.pause("short")
        if submit_rect:
            w32.click_at(submit_rect["x"], submit_rect["y"])
            ok = True
        else:
            ok = os_click_btn("sign\\s*up")
        print(f"Sign Up -> OS click: {ok}")
        _t_click = time.time()
        rob, _ref = wait_cookie_checked(30, _t_click)
        if rob:
            save_account(rob)
            return 0
        if _ref:
            print(f"refusal screen detected: {_ref} at "
                  f"+{time.time() - _t_click:.0f}s; ending attempt")
            return 1
        if _hung():
            print(f"no answer +{time.time() - _t_click:.0f}s after the click "
                  "(form up, submit button greyed out or spinning); ending attempt")
            return 1
        # the "try again" pattern: form still alive -> re-click, re-check
        for retry in range(3):
            alive = ev(ws, "!!document.getElementById('signup-username')")
            if not alive:
                rob = wait_cookie(10)
                if rob:
                    save_account(rob)
                    return 0
                print("form gone after submit; checking one more time done")
                break
            print(f"form alive; retry #{retry+1} after PX re-score")
            w32.focus()
            time.sleep(random.uniform(12, 18))
            w32.pause("medium")
            os_click_btn(submit_re := "sign\\s*up")
            rob = wait_cookie(30, quiet=False)
            if rob:
                save_account(rob)
                return 0
        print("no account captured in this window")
        return 1
    else:
        final_fired = False

    if not classic:
        for attempt in range(14):
            # passkey dialog open?
            panel_open = ev(ws, """
                !!Array.from(document.querySelectorAll('[role=dialog],[aria-modal=true]'))
                    .find(e => e.offsetParent !== null)
            """)
            if panel_open:
                ok = os_click_expr("""
                    Array.from(document.querySelectorAll('[role=dialog],[aria-modal=true]'))
                      .filter(d => d.offsetParent !== null)
                      .flatMap(d => Array.from(d.querySelectorAll('button,[role=button]')))
                      .find(b => /\\bback\\b/i.test((b.innerText||'') + ' ' + (b.getAttribute('aria-label')||'')))
                """)
                print(f"catch-up[{attempt}]: passkey DIALOG -> Back: {ok}")
                w32.pause("short")
                continue
            pw = ev(ws, "(document.getElementById('signup-v2-password')||{}).value ? document.getElementById('signup-v2-password').value.length : 0") or 0
            body_l = str(ev(ws, "document.body.innerText.toLowerCase()"))
            # the password screen is identified by its heading, not by the
            # collapsed placeholder input that exists on step 1 too
            pw_screen = "choose how you sign in" in body_l
            cont = ev(ws, """
                (() => {
                  const shown = e => { const b = e.getBoundingClientRect();
                                       return b.width > 0 && b.height > 0; };
                  const bs = Array.from(document.querySelectorAll('button,[role=button]'))
                    .filter(b => shown(b));
                  const lab = b => ((b.innerText||'').trim() + ' ' + (b.getAttribute('aria-label')||''));
                  const c = bs.find(b => /\\bcontinue\\b/i.test(lab(b)));
                  return c ? !(c.disabled || c.getAttribute('aria-disabled') === 'true') : null;
                })()
            """)
            if pw == 0 and pw_screen:
                # password screen FIRST: an enabled Continue also exists here
                # (collapsed), so checking cont before this burned 14 clicks
                r = ev(ws, """
                    (() => {
                      const p = document.getElementById('signup-v2-password');
                      if (!p) return null;
                      p.scrollIntoView({block:'center'});
                      const b = p.getBoundingClientRect();
                      return {x: Math.round(b.x + b.width*0.15), y: Math.round(b.y + b.height/2)};
                    })()
                """)
                if r:
                    w32.click_at(r["x"], r["y"])
                    w32.pause("short")
                    w32.type_text(pwd)
                    w32.pause("short")
                now = ev(ws, "document.getElementById('signup-v2-password').value.length")
                print(f"catch-up[{attempt}]: pw step -> field holds {now} chars")
                rob = wait_cookie(6)
                if rob:
                    save_account(rob)
                    return 0
                continue
            if pw == 0 and cont:
                ok = os_click_btn("\\bcontinue\\b")
                print(f"catch-up[{attempt}]: Continue -> OS click: {ok}")
                w32.pause("medium")
                continue
            if pw > 0 and not final_fired:
                # password filled: OS click Add password, flip UA, final Continue
                ok = os_click_btn("add\\s*password")
                print(f"catch-up[{attempt}]: Add password -> OS click: {ok}")
                w32.pause("short")
                rob = wait_cookie(20, quiet=False)
                if rob:
                    save_account(rob)
                    return 0
                w32.pause("medium")
                # capture every enabled button BEFORE the UA flip (the app-UA page
                # is a stub) and pick the submit-ish one by text after the flip
                buttons = ev(ws, """
                  JSON.stringify(Array.from(document.querySelectorAll('button'))
                    .filter(b => !b.disabled && b.offsetParent !== null)
                    .map(b => { const r = b.getBoundingClientRect();
                      return {t: (b.innerText||'').trim(),
                              x: Math.round(r.x + r.width/2),
                              y: Math.round(r.y + r.height/2)}; }))
                """) or "[]"
                rpc(ws, "Network.setUserAgentOverride", {"userAgent": APP_UA})
                print("UA flipped to the Roblox app identity")
                w32.pause("short")
                import json as _json
                try:
                    cands = _json.loads(buttons)
                except Exception:
                    cands = []
                target = next((c for c in cands
                               if any(k in (c.get("t") or "").lower()
                                      for k in ("continue", "sign up", "signup", "create"))),
                              cands[-1] if cands else None)
                if target:
                    w32.click_at(target["x"], target["y"])
                    ok2 = True
                    print(f"  final button picked: {target.get('t')!r} at ({target['x']},{target['y']})")
                else:
                    ok2 = os_click_btn("\\bcontinue\\b")
                print(f"catch-up[{attempt}]: final Continue -> OS click: {ok2}")
                _t_click = time.time()
                rob, _ref = wait_cookie_checked(30, _t_click)
                if rob:
                    save_account(rob)
                    return 0
                if _ref:
                    print(f"refusal screen detected: {_ref} at "
                          f"+{time.time() - _t_click:.0f}s; ending attempt")
                    return 1
                if _hung():
                    print(f"no answer +{time.time() - _t_click:.0f}s after the click "
                          "(form up, submit button greyed out or spinning); ending attempt")
                    return 1
                # the "try again" pattern
                for retry in range(3):
                    alive = ev(ws, "!!document.getElementById('signup-username')")
                    if not alive:
                        rob = wait_cookie(10)
                        if rob:
                            save_account(rob)
                            return 0
                        break
                    print(f"form alive; retry #{retry+1} after PX re-score")
                    w32.focus()
                    time.sleep(random.uniform(12, 18))
                    w32.pause("medium")
                    os_click_btn("\\bcontinue\\b")
                    rob = wait_cookie(30, quiet=False)
                    if rob:
                        save_account(rob)
                        return 0
                print("no account captured in this window")
                return 1
            if pw > 0 and final_fired:
                print(f"catch-up[{attempt}]: submitted; watching")
                break
            print(f"catch-up[{attempt}]: idle (cont={cont}, pw={pw})")
            w32.pause("medium")

    # 5) final sweep: cookie can land even after the loops end
    rob = wait_cookie(12)
    if rob:
        save_account(rob)
        return 0
    print("no account captured in this window")
    print("done; window stays open until the host stops.")
    return 1


if __name__ == "__main__":
    sys.exit(main())
