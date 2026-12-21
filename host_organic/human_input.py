"""human_input.py — keystroke-dynamics + pointer model on top of win32_input (SendInput).

Models the structural human signals that behavioural scoring reads:
  * dwell (keydown->keyup): lognormal, per-finger medians (pinky slower),
    occasional longer holds; modifiers slower
  * flight (keyup->next keydown): QWERTY digraph geometry (hand alternation
    faster, same-finger slower), same-key doubles slow; lognormal noise
  * rollover: next keydown BEFORE previous keyup (~22% of adjacent pairs)
  * shift physics: Shift keydown leads the char keydown, Shift keyup lags
    the char keyup; Shift is held across consecutive shifted chars
  * burstiness: thinking pauses at word boundaries / before digit runs /
    before symbols in passwords, plus rare micro-hesitations mid-word
  * organic errors: adjacent-key typo / transposition / doubled letter then
    Backspace correction and retype
  * pointer: curved Bezier path with min-jerk velocity, jitter, optional
    overshoot + correction, hover settle, press dwell

All events go through SendInput (isTrusted=true, full keydown/input/keyup
lifecycle, inputType=insertText).
"""
import ctypes
import math
import random
import sys
import time
from ctypes import wintypes

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2\w5")
import win32_input as w32

user32 = w32.user32
try:
    ctypes.windll.winmm.timeBeginPeriod(1)
except Exception:
    pass

SHIFT = 0x10
VK_BACK = 0x08
VK_TAB = 0x09
KEYEVENTF_SCANCODE = 0x0008
_mapvk = user32.MapVirtualKeyW


def _key_sc(vk, up=False):
    """Send a key via scancode (Chrome fills KeyboardEvent.code from it)."""
    sc = _mapvk(vk, 0) & 0xFF
    flags = KEYEVENTF_SCANCODE | (w32.KEYEVENTF_KEYUP if up else 0)
    inp = w32.INPUT(type=w32.INPUT_KEYBOARD)
    inp.u.ki = w32.KEYBDINPUT(0, sc, flags, 0, None)
    w32._send([inp])

# ---------------------------------------------------------------- QWERTY geometry
_LP, _LR, _LM, _LI = "LP", "LR", "LM", "LI"
_RI, _RM, _RR, _RP = "RI", "RM", "RR", "RP"
_T = "T"

GEOM = {}  # char -> (row, x, finger)


def _row(keys, row, x0, fingers, step=1.0):
    for i, (k, f) in enumerate(zip(keys, fingers)):
        GEOM[k] = (row, x0 + i * step, f)


_row("`1234567890-=", 0, 0.0,
     [_LP, _LP, _LR, _LM, _LI, _LI, _RI, _RI, _RM, _RR, _RP, _RP, _RP])
_row("qwertyuiop[]\\", 1, 0.5,
     [_LP, _LR, _LM, _LI, _LI, _RI, _RI, _RM, _RR, _RP, _RP, _RP])
_row("asdfghjkl;'", 2, 0.75,
     [_LP, _LR, _LM, _LI, _LI, _RI, _RI, _RM, _RR, _RP, _RP])
_row("zxcvbnm,./", 3, 1.25,
     [_LP, _LR, _LM, _LI, _LI, _RI, _RI, _RM, _RR, _RP])
GEOM[" "] = (4, 5.0, _T)

_BASE_VK = {"-": 0xBD, "=": 0xBB, "[": 0xDB, "]": 0xDD, "\\": 0xDC, ";": 0xBA,
            "'": 0xDE, ",": 0xBC, ".": 0xBE, "/": 0xBF, "`": 0xC0}

# shifted symbol -> base key
_SHIFT_MAP = {}
for sym, base in w32._SHIFTED.items():
    _SHIFT_MAP[sym] = base


def _base_char(ch):
    """The physical key (lowercase/punct) for a typed char, plus shift flag."""
    if ch.isalpha():
        return ch.lower(), ch.isupper()
    if ch.isdigit() or ch == " ":
        return ch, False
    if ch in _SHIFT_MAP:
        return _SHIFT_MAP[ch], True
    return ch, False


def _keyinfo(ch):
    base, shift = _base_char(ch)
    if base.isalpha():
        vk = ord(base.upper())
    elif base.isdigit():
        vk = ord(base)
    elif base == " ":
        vk = 32
    else:
        vk = _BASE_VK.get(base, ord(base.upper()))
    g = GEOM.get(base, GEOM.get(ch, (2, 5.0, _RI)))
    return {"vk": vk, "shift": shift, "finger": g[2], "hand": g[2][0],
            "x": g[1], "y": float(g[0])}


def _neighbours(ch, n=3):
    """Nearest physical keys (for realistic adjacent-key typos)."""
    base, _ = _base_char(ch)
    if base not in GEOM:
        return []
    r0, x0, _ = GEOM[base]
    cand = []
    for k, (r, x, f) in GEOM.items():
        if k == base or k == " ":
            continue
        d = math.hypot((x - x0) * 1.0, (r - r0) * 1.1)
        if d <= 1.6:
            cand.append((d, k))
    cand.sort()
    return [k for _, k in cand[:n]]


# ---------------------------------------------------------------- distributions
_DWELL_MED = {_LP: 104, _LR: 95, _LM: 88, _LI: 82, _RI: 82, _RM: 88,
              _RR: 95, _RP: 104, _T: 80}


def _lognorm(median, sigma):
    return median * math.exp(random.gauss(0.0, sigma))


def _sample_dwell(finger, style="normal"):
    d = _lognorm(_DWELL_MED.get(finger, 85), 0.22)
    if random.random() < 0.12:
        d *= random.uniform(1.2, 1.6)
    if style == "password":
        d *= 1.12
    return max(45.0, min(230.0, d)) / 1000.0


def _sample_flight(a, b, style="normal"):
    """a, b: (hand, finger, x, y) of consecutive keys."""
    if a is None or b is None:
        return _lognorm(115, 0.25) / 1000.0
    ha, fa, xa, ya = a
    hb, fb, xb, yb = b
    dist = math.hypot(xa - xb, ya - yb)
    if ha == hb and fa == fb:
        base = 200 + 4 * dist          # same finger (incl. double letter)
    elif ha != hb:
        base = 86 + 6 * dist           # hand alternation
    else:
        base = 118 + 14 * dist         # same hand, different finger
    if style == "password":
        base *= 1.12
    f = _lognorm(base, 0.22)
    return max(25.0, f) / 1000.0


def _geo(info):
    return (info["hand"], info["finger"], info["x"], info["y"])


# ---------------------------------------------------------------- typo planning
def _plan_actions(text, p_typo=0.0, max_typos=2):
    """Expand text into keystroke actions: ('ch', c) / ('bs', None) / ('pause', s)."""
    acts = []
    i = 0
    n = len(text)
    typos = 0
    while i < n:
        ch = text[i]
        if (p_typo > 0 and typos < max_typos and i > 0 and ch.isalnum()
                and random.random() < p_typo and n - i >= 2):
            kind = random.choice(["sub", "sub", "sub", "trans", "dup"])
            if kind == "sub":
                nb = _neighbours(ch)
                if nb:
                    acts += [("ch", random.choice(nb)),
                             ("pause", random.uniform(0.25, 0.7)),
                             ("bs", None),
                             ("pause", random.uniform(0.12, 0.30))]
                    typos += 1
                    continue  # same i -> retype the proper char next
            elif kind == "trans" and i + 1 < n and text[i + 1].isalnum():
                acts += [("ch", text[i + 1]), ("ch", text[i]),
                         ("pause", random.uniform(0.30, 0.8)),
                         ("bs", None), ("bs", None),
                         ("pause", random.uniform(0.15, 0.35)),
                         ("ch", text[i]), ("ch", text[i + 1])]
                typos += 1
                i += 2
                continue
            elif kind == "dup":
                acts += [("ch", ch), ("ch", ch),
                         ("pause", random.uniform(0.25, 0.6)),
                         ("bs", None),
                         ("pause", random.uniform(0.10, 0.25))]
                typos += 1
                i += 1
                continue
        acts.append(("ch", ch))
        i += 1
    return acts


def _add_pauses(acts, style="normal"):
    """Insert human hesitation pauses at semantic boundaries."""
    out = []
    n = len(acts)
    for i, (kind, val) in enumerate(acts):
        out.append((kind, val))
        if kind != "ch":
            continue
        prev_ch = acts[i - 1][1] if i > 0 and acts[i - 1][0] == "ch" else ""
        nxt_ch = acts[i + 1][1] if i + 1 < n and acts[i + 1][0] == "ch" else ""
        # after separators
        if val in "_@.- " and random.random() < 0.55:
            out.append(("pause", random.uniform(0.18, 0.6)))
        # before a digit run
        elif val.isdigit() and not prev_ch.isdigit() and random.random() < 0.5:
            out.append(("pause", random.uniform(0.15, 0.5)))
        # before a symbol (password strength thinking)
        elif style == "password" and not val.isalnum() and random.random() < 0.6:
            out.append(("pause", random.uniform(0.15, 0.45)))
        # rare micro-hesitation mid-word
        elif random.random() < 0.02:
            out.append(("pause", random.uniform(0.2, 0.45)))
    return out


# ---------------------------------------------------------------- scheduler
def _schedule(acts, style="normal", p_roll=0.28):
    """Turn actions into timed SendInput events (time, down?, vk)."""
    ev = []
    t = 0.0
    shift_held = False
    prev_geo = None

    def next_key_idx(i):
        for j in range(i + 1, len(acts)):
            if acts[j][0] != "pause":
                return j
        return None

    for i, (kind, val) in enumerate(acts):
        if kind == "pause":
            t += val
            continue
        if kind == "bs":
            info = {"vk": VK_BACK, "shift": False, "finger": _RP, "hand": "R",
                    "x": 10.5, "y": 2.0}
        else:
            info = _keyinfo(val)

        if info["shift"] and not shift_held:
            ev.append((t, True, SHIFT))
            shift_held = True
            t += random.uniform(0.045, 0.115)   # modifier lead

        td = t
        dwell = _sample_dwell(info["finger"], style)
        tu = td + dwell
        ev.append((td, True, info["vk"]))
        ev.append((tu, False, info["vk"]))

        # shift release (look ahead)
        nj = next_key_idx(i)
        next_needs_shift = False
        if nj is not None:
            nk, nv = acts[nj]
            next_needs_shift = False if nk == "bs" else _keyinfo(nv)["shift"]
        su_time = None
        if shift_held and not next_needs_shift:
            su_time = tu + random.uniform(0.025, 0.08)
            ev.append((su_time, False, SHIFT))
            shift_held = False

        cur_geo = _geo(info)
        if nj is not None:
            nk, nv = acts[nj]
            n_info = ({"vk": VK_BACK, "shift": False, "finger": _RP, "hand": "R",
                       "x": 10.5, "y": 2.0} if nk == "bs" else _keyinfo(nv))
            flight = _sample_flight(prev_geo if prev_geo else cur_geo,
                                    _geo(n_info), style)
            # rollover only for plain letter/digit pairs, no shift involved
            if (p_roll and random.random() < p_roll and not info["shift"]
                    and not n_info["shift"] and kind == "ch" and nk == "ch"
                    and val.isalnum() and nv.isalnum()):
                overlap = random.uniform(0.012, 0.045)
                t = max(td + 0.018, tu - overlap)
            else:
                t = tu + flight
            # never let next keydown happen before the shift release settles
            if su_time is not None:
                t = max(t, su_time + 0.008)
        prev_geo = cur_geo

    ev.sort(key=lambda e: e[0])
    return ev


def type_human(text, style="normal", p_typo=0.0, max_typos=2,
               initial_pause=(0.35, 1.1), p_roll=0.28):
    """Type text with full human keystroke dynamics via SendInput."""
    acts = _plan_actions(text, p_typo=p_typo, max_typos=max_typos)
    acts = _add_pauses(acts, style=style)
    if initial_pause:
        acts = [("pause", random.uniform(*initial_pause))] + acts
    ev = _schedule(acts, style=style, p_roll=p_roll)
    t0 = time.perf_counter()
    for te, down, vk in ev:
        w = t0 + te - time.perf_counter()
        if w > 0:
            time.sleep(w)
        _key_sc(vk, up=not down)
    # let the last keyup land
    tail = t0 + ev[-1][0] - time.perf_counter() if ev else 0
    if tail > 0:
        time.sleep(tail)
    return acts


def press_key_human(vk, hold=None):
    """Single key with a human dwell."""
    d = hold if hold is not None else _lognorm(95, 0.22) / 1000.0
    _key_sc(vk)
    time.sleep(d)
    _key_sc(vk, up=True)


def tab_key():
    press_key_human(VK_TAB)


# ---------------------------------------------------------------- pointer
def _send_move_abs(x, y):
    sw = user32.GetSystemMetrics(0) or 1920
    sh = user32.GetSystemMetrics(1) or 1080
    nx = int(round(x * 65535.0 / (sw - 1)))
    ny = int(round(y * 65535.0 / (sh - 1)))
    inp = w32.INPUT(type=w32.INPUT_MOUSE)
    inp.u.mi = w32.MOUSEINPUT(nx, ny, 0,
                             w32.MOUSEEVENTF_MOVE | w32.MOUSEEVENTF_ABSOLUTE, 0, None)
    w32._send([inp])


def move_to(x, y, dur=None, curve=True):
    """Curved Bezier path with min-jerk velocity, jitter and light overshoot."""
    tx, ty = w32.to_screen(x, y)
    cpt = wintypes.POINT()
    user32.GetCursorPos(ctypes.byref(cpt))
    sx, sy = cpt.x, cpt.y
    dist = math.hypot(tx - sx, ty - sy)
    if dist < 2:
        return
    if dur is None:
        dur = min(0.95, max(0.16, 0.085 + dist * 0.00042)) * random.uniform(0.85, 1.18)

    # control point: perpendicular bow
    mx, my = (sx + tx) / 2.0, (sy + ty) / 2.0
    if curve and dist > 40:
        bow = random.gauss(0, dist * 0.16)
        bow = max(-0.28 * dist, min(0.28 * dist, bow))
        nx_, ny_ = -(ty - sy) / dist, (tx - sx) / dist
        cx_, cy_ = mx + nx_ * bow, my + ny_ * bow
    else:
        cx_, cy_ = mx, my

    steps = max(10, int(dur / 0.012))
    prev = None
    for i in range(1, steps + 1):
        s = i / float(steps)
        e = s * s * s * (10 - 15 * s + 6 * s * s)  # min-jerk
        bx = (1 - e) ** 2 * sx + 2 * (1 - e) * e * cx_ + e * e * tx
        by = (1 - e) ** 2 * sy + 2 * (1 - e) * e * cy_ + e * e * ty
        jx = bx + random.gauss(0, 0.9 if i < steps else 0)
        jy = by + random.gauss(0, 0.9 if i < steps else 0)
        px, py = int(round(jx)), int(round(jy))
        if (px, py) != prev:
            _send_move_abs(px, py)
            prev = (px, py)
        time.sleep(max(0.0, dur / steps + random.uniform(-0.003, 0.004)))

    # occasional overshoot then correction
    if random.random() < 0.18 and dist > 80:
        dxn, dyn = (tx - sx) / dist, (ty - sy) / dist
        ox = tx + dxn * random.uniform(3, 9)
        oy = ty + dyn * random.uniform(3, 9)
        _send_move_abs(int(round(ox)), int(round(oy)))
        time.sleep(random.uniform(0.05, 0.12))
        _send_move_abs(tx, ty)

    _send_move_abs(tx, ty)
    # settle: tiny drift + micro pause (hover)
    for _ in range(random.randint(1, 3)):
        _send_move_abs(tx + random.randint(-2, 2), ty + random.randint(-2, 2))
        time.sleep(random.uniform(0.012, 0.035))
    _send_move_abs(tx, ty)
    time.sleep(random.uniform(0.06, 0.15))


def click_at(x, y):
    move_to(x, y)
    time.sleep(random.uniform(0.05, 0.18))
    w32._mouse(0, 0, w32.MOUSEEVENTF_LEFTDOWN)
    time.sleep(random.uniform(0.06, 0.14))
    w32._mouse(0, 0, w32.MOUSEEVENTF_LEFTUP)
    time.sleep(random.uniform(0.05, 0.15))


def wheel_human(notches):
    """Scroll in a few small increments like a person."""
    total = 0
    sign = -1 if notches < 0 else 1
    left = abs(notches)
    while left > 0:
        step = min(left, random.choice([1, 1, 2]))
        w32.wheel(sign * step)
        left -= step
        time.sleep(random.uniform(0.04, 0.11))
    time.sleep(random.uniform(0.2, 0.5))
