#!/usr/bin/env python3
"""Auto pipeline: new cookie line -> LDPlayer VM5 login -> Adopt Me join -> world.

Input : C:\\px-signup\\new_cookies.txt   lines:  Name:prefix:cookie... (format as delivered)
State : C:\\px-signup\\autojoin_state.json  (accounts already processed)
Logs  : C:\\px-signup\\autojoin_results.jsonl ; shots in C:\\px-signup\\autojoin_out\\
Run   : python autojoin.py            (process all unprocessed, exit)
        python autojoin.py --watch    (poll the file, process new lines forever)
"""
import json, os, re, socket, sqlite3, shutil, subprocess, sys, time, zlib, struct
import urllib.request, urllib.error

BASE = r"C:\px-signup"
ADB = os.path.join(BASE, "platform-tools", "adb.exe")
SERIAL = os.environ.get("AJ_SERIAL", "127.0.0.1:5565")
if "--serial" in sys.argv:
    SERIAL = sys.argv[sys.argv.index("--serial") + 1]
ADB_P = ["-P", "5038", "-s", SERIAL]
CNW = 0x08000000 if os.name == "nt" else 0  # CREATE_NO_WINDOW: never flash a console for adb children
CLAIMS = os.path.join(BASE, "claims")
OUT = os.path.join(BASE, "autojoin_out")
CREDS = os.path.join(BASE, "new_cookies.txt")
STATE = os.path.join(BASE, "autojoin_state.json")
RESULTS = os.path.join(BASE, "autojoin_results.jsonl")
TEMPLATE_DB = os.path.join(BASE, "rbx_Cookies_orig")
WORK_DB = os.path.join(BASE, "rbx_Cookies_new_" + SERIAL.rsplit(":", 1)[-1] + ".db")
DEV_DB = "/data/data/com.roblox.client/app_webview/Default/Cookies"
APPSTORAGE = "/data/data/com.roblox.client/files/appData/LocalStorage/appStorage.json"
PLACE = 920587237
PKG = "com.roblox.client"
DEEP = "roblox://experiences/start?placeId=%d" % PLACE

os.makedirs(OUT, exist_ok=True)

# ---- per-emulator VPN egress: exit-IP check + server rotation ----
VPN = os.path.join(BASE, "vpn")
POOL = os.path.join(VPN, "pool")
ROTATE_EVERY = int(os.environ.get("AJ_ROTATE_EVERY", "3") or 0)  # 0 = rotation off
CLAIM_STALE = int(os.environ.get("AJ_CLAIM_STALE", "3600") or 0)  # steal claims older than this (worker died mid-run)
ANR_TAP = (430, 484)  # "Wait" row of Android's "System UI isn't responding" dialog (1280x720)
SERIALS = ["127.0.0.1:5555", "127.0.0.1:5557", "127.0.0.1:5559", "127.0.0.1:5561", "127.0.0.1:5563",
           "127.0.0.1:5565", "127.0.0.1:5567", "127.0.0.1:5569", "127.0.0.1:5571", "127.0.0.1:5573",
           "127.0.0.1:5575", "127.0.0.1:5577", "127.0.0.1:5579", "127.0.0.1:5581", "127.0.0.1:5583",
           "127.0.0.1:5585", "127.0.0.1:5587", "127.0.0.1:5589", "127.0.0.1:5591", "127.0.0.1:5593"]
_HIP: "str | None" = None


def dev_ip(serial=None):
    a = [ADB, "-P", "5038", "-s", serial or SERIAL, "shell", "curl", "-s", "--max-time", "12", "https://api.ipify.org"]
    try:
        r = subprocess.run(a, capture_output=True, timeout=45, creationflags=CNW)
        t = (r.stdout or b"").decode("utf-8", "replace").strip()
        return t if re.match(r"^\d+\.\d+\.\d+\.\d+$", t) else ""
    except Exception:
        return ""


def host_ip():
    global _HIP
    # no long-lived cache: the host uplink is a dynamic residential IP and can be re-leased mid-day
    try:
        _HIP = urllib.request.urlopen("https://api.ipify.org", timeout=15).read().decode().strip()
    except Exception:
        if _HIP is None:
            _HIP = ""
    return _HIP


def _rot_path():
    return os.path.join(VPN, "rot_%s.json" % SERIAL.rsplit(":", 1)[-1])


def load_rot():
    try:
        return json.load(open(_rot_path(), encoding="utf-8"))
    except Exception:
        return {"idx": 0}


def save_rot(d):
    with open(_rot_path(), "w", encoding="utf-8") as f:
        json.dump(d, f)


def pool_entries():
    out = []
    try:
        for line in open(os.path.join(POOL, "manifest.txt"), encoding="utf-8"):
            p = line.split()
            if len(p) >= 6:
                out.append(p)
    except FileNotFoundError:
        pass
    return out


def tcp_ok(ip, port, timeout=4):
    try:
        s = socket.create_connection((ip, int(port)), timeout=timeout)
        s.close()
        return True
    except Exception:
        return False


def used_ips():
    """Exit IPs currently recorded for the other 19 emulators (vpn/rot_<port>.json) - cheap, no adb."""
    out = set()
    try:
        mine = os.path.basename(_rot_path())
        for fn in os.listdir(VPN):
            if fn == mine or not (fn.startswith("rot_") and fn.endswith(".json")):
                continue
            try:
                d = json.load(open(os.path.join(VPN, fn), encoding="utf-8"))
                if d.get("ip"):
                    out.add(d["ip"])
            except Exception:
                pass
    except OSError:
        pass
    return out


def rotate_vpn(reason=""):
    """Swap this emulator's OpenVPN profile to the next pool server; True once a new distinct exit IP is up."""
    entries = pool_entries()
    if not entries:
        return False
    idx = int(load_rot().get("idx", 0))
    hi = host_ip()
    for _ in range(12):
        e = entries[idx % len(entries)]
        fn, host, ip = e[:3]
        port = e[3] if len(e) > 3 else 0
        idx += 1
        if port and not tcp_ok(ip, port):
            continue  # dead candidate: skip without touching the device (VPNGate churns hourly)
        if ip == hi or ip in used_ips():
            continue  # candidate exit already in use by another emulator (or is the host uplink)
        try:
            adb("shell", "am", "force-stop", "de.blinkt.openvpn")
            time.sleep(2)
            for _i in range(30):
                if adb("get-state", timeout=15).strip() == "device":
                    break
                time.sleep(1)
            adb("push", os.path.join(VPN, "vpnlist_empty.xml"), "/sdcard/vpnlist_empty.xml")
            adb("shell", "su", "0", "cp", "/sdcard/vpnlist_empty.xml", "/data/data/de.blinkt.openvpn/shared_prefs/VPNList.xml")
            adb("shell", "su", "0", "chown", "u0_a26:u0_a26", "/data/data/de.blinkt.openvpn/shared_prefs/VPNList.xml")
            for f_ in adb("shell", "su", "0", "ls", "/data/data/de.blinkt.openvpn/files").split():
                if f_.endswith(".cp"):
                    adb("shell", "su", "0", "rm", "/data/data/de.blinkt.openvpn/files/" + f_)
            for f_ in adb("shell", "ls", "/sdcard/Download").split():
                if f_.endswith(".ovpn"):
                    adb("shell", "rm", "-f", "/sdcard/Download/" + f_)
            adb("push", os.path.join(POOL, fn), "/sdcard/Download/dev.ovpn")
            adb("shell", "am", "start", "-n", "de.blinkt.openvpn/.activities.MainActivity")
            time.sleep(3)
            tap(1047, 99); time.sleep(2)
            tap(150, 507); time.sleep(2)
            tap(150, 290); time.sleep(0.8)
            tap(86, 670); time.sleep(3)
            tap(1230, 95); time.sleep(3)
            tap(80, 305); time.sleep(3)
            tap(940, 610)
            new_ip = ""
            for _j in range(8):
                time.sleep(2.5)
                new_ip = dev_ip()
                if new_ip and new_ip != hi:
                    break
            others = used_ips() if (new_ip and new_ip != hi) else set()
            if new_ip and new_ip != hi and new_ip not in others:
                rs = load_rot()
                rs.update({"idx": idx, "host": host, "ip": new_ip, "ts": time.strftime("%H:%M:%S"), "reason": reason})
                save_rot(rs)
                with open(os.path.join(VPN, "rot_log.txt"), "a", encoding="utf-8") as f:
                    f.write("%s %s %s -> %s %s (%s)\n" % (time.strftime("%H:%M:%S"), SERIAL, host, new_ip, ip, reason))
                return True
        except Exception as e:
            print("rotate err", e, flush=True)
    rs = load_rot()
    rs["idx"] = idx
    save_rot(rs)
    return False


def maybe_rotate(rec):
    if ROTATE_EVERY <= 0:
        return
    rs = load_rot()
    if rec.get("final") == "joined_world":
        rs["joined_since"] = int(rs.get("joined_since", 0)) + 1
    rs["gate_streak"] = int(rs.get("gate_streak", 0)) + 1 if rec.get("final") in ("gate_fail", "login_fail") else 0
    save_rot(rs)
    reason = ""
    if int(rs.get("joined_since", 0)) >= ROTATE_EVERY:
        reason = "joined>=%d" % ROTATE_EVERY
    elif rs.get("gate_streak", 0) >= 2:
        reason = "gate/login_fail x2"
    if not reason:
        return
    print("rotate:", reason, flush=True)
    if rotate_vpn(reason):
        rs = load_rot()
        rs["joined_since"] = 0
        rs["gate_streak"] = 0
        save_rot(rs)
        print("rotated to", rs.get("host"), rs.get("ip"), flush=True)


def adb(*a, timeout=90):
    try:
        r = subprocess.run([ADB] + ADB_P + list(a), capture_output=True, timeout=timeout, creationflags=CNW)
        return (r.stdout or b"").decode("utf-8", "replace")
    except subprocess.TimeoutExpired:
        return ""


def tap(x, y):
    adb("shell", "input", "tap", str(x), str(y))


def hold():
    adb("shell", "input", "swipe", "636", "256", "646", "256", "20000", timeout=90)


def anr_dismiss():
    """Android's 'System UI isn't responding' ANR dialog sits above the challenge and swallows every tap.
    Detect via the focused-window dump and press its 'Wait' row so the hold can land."""
    try:
        d = adb("shell", "dumpsys window windows | grep mCurrentFocus", timeout=25)
    except Exception:
        return False
    if "Application Not Responding" in d:
        tap(*ANR_TAP)
        time.sleep(2)
        return True
    return False


def shot(name):
    adb("shell", "screencap", "-p", "/sdcard/aj.png")
    local = os.path.join(OUT, name)
    adb("pull", "/sdcard/aj.png", local)
    return local


# ---------- tiny PNG decoder (to spot the green Play! button) ----------
def png_decode(path):
    data = open(path, "rb").read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not png")
    pos, idat, w, h, ct = 8, b"", 0, 0, 0
    while pos < len(data):
        ln = struct.unpack(">I", data[pos:pos + 4])[0]
        typ = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + ln]
        pos += 12 + ln
        if typ == b"IHDR":
            w, h, _bd, ct, _c, _f, _i = struct.unpack(">IIBBBBB", chunk)
        elif typ == b"IDAT":
            idat += chunk
        elif typ == b"IEND":
            break
    raw = zlib.decompress(idat)
    bpp = {0: 1, 2: 3, 4: 2, 6: 4}[ct]
    stride = w * bpp
    out = bytearray(h * stride)
    prev = bytearray(stride)
    p = 0
    for y in range(h):
        f = raw[p]; p += 1
        line = bytearray(raw[p:p + stride]); p += stride
        if f == 1:
            for i in range(bpp, stride):
                line[i] = (line[i] + line[i - bpp]) & 255
        elif f == 2:
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 255
        elif f == 3:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0
                line[i] = (line[i] + ((a + prev[i]) >> 1)) & 255
        elif f == 4:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                pa = abs(b - c); pb = abs(a - c); pc = abs(a + b - 2 * c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 255
        out[y * stride:(y + 1) * stride] = line
        prev = line
    return w, h, bpp, out


def mean_region(w, h, bpp, out, x0, y0, x1, y1):
    rs = gs = bs = n = 0
    for y in range(y0, y1, 2):
        base = y * w * bpp
        for x in range(x0, x1, 2):
            i = base + x * bpp
            rs += out[i]; gs += out[i + 1]; bs += out[i + 2]; n += 1
    return rs / n, gs / n, bs / n


def white_ratio(w, h, bpp, out, x0, y0, x1, y1):
    wt = n = 0
    for y in range(y0, y1, 4):
        base = y * w * bpp
        for x in range(x0, x1, 4):
            i = base + x * bpp
            if out[i] > 215 and out[i + 1] > 215 and out[i + 2] > 215:
                wt += 1
            n += 1
    return wt / max(n, 1)


def play_dialog_visible(path):
    try:
        w, h, bpp, out = png_decode(path)
        r, g, b = mean_region(w, h, bpp, out, 560, 580, 640, 625)
        return g > 180 and (g - r) > 30 and (g - b) > 30
    except Exception:
        return False


def consent_visible(path):
    """OneTrust-style cookie consent page (white Accept All + Decline All buttons)."""
    try:
        w, h, bpp, out = png_decode(path)
        a = white_ratio(w, h, bpp, out, 760, 555, 940, 615)
        b = white_ratio(w, h, bpp, out, 1010, 555, 1200, 615)
        return a > 0.45 and b > 0.45
    except Exception:
        return False


def disconnected_dialog(path):
    """'Disconnected ... Error Code: 273' dialog with white Reconnect button."""
    try:
        w, h, bpp, out = png_decode(path)
        a = white_ratio(w, h, bpp, out, 660, 505, 990, 560)
        r, g, b = mean_region(w, h, bpp, out, 400, 150, 880, 200)
        return a > 0.4 and r < 90 and g < 90 and b < 90
    except Exception:
        return False


def agree_dialog(path):
    """Updated Agreements dialog: big blue I Agree button at bottom center."""
    try:
        w, h, bpp, out = png_decode(path)
        r, g, b = mean_region(w, h, bpp, out, 300, 580, 850, 620)
        return b > 140 and (b - r) > 40
    except Exception:
        return False


def webview_closable(path):
    """In-app browser page (ToS/Privacy article): light header bar + X at top-left."""
    try:
        w, h, bpp, out = png_decode(path)
        return white_ratio(w, h, bpp, out, 0, 0, 1280, 90) > 0.45
    except Exception:
        return False


def challenge_ready(path):
    """Dark 'Press and hold' button (b~131) vs stuck pressed state (b~255)."""
    try:
        w, h, bpp, out = png_decode(path)
        r, g, b = mean_region(w, h, bpp, out, 400, 220, 950, 295)
        return 60 < b < 200 and b > g
    except Exception:
        return False


# ---------- http ----------
def api_auth(cookie):
    req = urllib.request.Request("https://users.roblox.com/v1/users/authenticated",
                                 headers={"Cookie": ".ROBLOSECURITY=" + cookie, "User-Agent": "Roblox/WinInet"})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            o = json.loads(r.read().decode("utf-8", "replace"))
            return r.status, o.get("name"), o.get("id"), ""
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", "replace")
        try:
            msg = json.loads(body)["errors"][0]["message"]
        except Exception:
            msg = body[:100]
        return e.code, None, None, msg
    except Exception as e:
        return -1, None, None, type(e).__name__


def _shq(s):
    return "'" + s.replace("'", "'\\''") + "'"


def dev_http(url, cookie=None, body=None, token=None, max_time=30):
    """One HTTP request from INSIDE the emulator: adb shell curl rides tun0, i.e. the same
    VPN exit IP the Roblox app will use (api_auth() on the worker host used the host uplink).
    Returns (status, body_text, x_csrf_token or None)."""
    cmd = "curl -s -S --max-time %d -i -X %s" % (max_time, "POST" if body is not None else "GET")
    if cookie:
        cmd += " -H " + _shq("Cookie: .ROBLOSECURITY=" + cookie)
    cmd += " -H 'User-Agent: Roblox/WinInet' -H 'Accept: application/json'"
    if body is not None:
        cmd += " -H 'Content-Type: application/json'"
    if token:
        cmd += " -H " + _shq("X-CSRF-TOKEN: " + token)
    if body is not None:
        cmd += " -d " + _shq(body)
    cmd += " " + _shq(url)
    out = adb("shell", cmd, timeout=max_time + 40)
    if not out:
        return -1, "", None
    txt = out.replace("\r\r\n", "\n").replace("\r\n", "\n").replace("\r", "\n")
    m = re.search(r"^HTTP/\S+\s+(\d{3})", txt, re.M)
    status = int(m.group(1)) if m else -1
    i = txt.find("\n\n")
    head = txt[:i] if i >= 0 else txt
    b = txt[i + 2:] if i >= 0 else ""
    csrf = None
    for ln in head.split("\n"):
        if ln.lower().startswith("x-csrf-token:"):
            csrf = ln.split(":", 1)[1].strip()
    return status, b, csrf


def dev_api_auth(cookie):
    """api_auth() through the device tunnel (same exit IP the app will use)."""
    s, t, _ = dev_http("https://users.roblox.com/v1/users/authenticated", cookie)
    if s == 200:
        try:
            o = json.loads(t)
            return 200, o.get("name"), o.get("id"), ""
        except Exception:
            return -1, None, None, "parse"
    msg = ""
    try:
        msg = json.loads(t)["errors"][0]["message"]
    except Exception:
        msg = (t or "")[:100]
    return s, None, None, msg


# ---------- device ----------
def build_db(cookie):
    shutil.copyfile(TEMPLATE_DB, WORK_DB)
    now = int((time.time() + 11644473600) * 1_000_000)
    exp = now + 365 * 24 * 3600 * 1_000_000
    con = sqlite3.connect(WORK_DB)
    con.execute("DELETE FROM cookies WHERE host_key=? AND name=? AND path=?", ('.roblox.com', '.ROBLOSECURITY', '/'))
    con.execute("""INSERT INTO cookies (creation_utc, host_key, name, value, path, expires_utc,
        is_secure, is_httponly, last_access_utc, has_expires, is_persistent, priority,
        encrypted_value, samesite, source_scheme, source_port, is_same_party)
        VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)""",
                (now, '.roblox.com', '.ROBLOSECURITY', cookie, '/', exp, 1, 1, now, 1, 1, 1,
                 b'', -1, 2, 443, 0))
    con.commit(); con.close()


def inject_and_launch():
    adb("shell", "am", "force-stop", PKG)
    time.sleep(2)
    adb("push", WORK_DB, "/sdcard/rbx_Cookies_new")
    adb("shell", "su", "0", "cp", "/sdcard/rbx_Cookies_new", DEV_DB)
    adb("shell", "su", "0", "chown", "10028:10028", DEV_DB)
    adb("shell", "su", "0", "chmod", "600", DEV_DB)
    adb("shell", "su", "0", "rm", "-f", DEV_DB + "-journal")
    adb("shell", "monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1")
    time.sleep(42)


def appstorage_user():
    out = adb("shell", "su", "0", "cat", APPSTORAGE)
    n = re.search(r'"Username"\s*:\s*"([^"]+)"', out)
    i = re.search(r'"UserId"\s*:\s*"?(\d+)', out)
    return (n.group(1) if n else None, i.group(1) if i else None)


def logcat(n=400):
    return adb("shell", "logcat", "-d", "-t", str(n))


JOIN_RE = re.compile(r"Joining game|Entered play|Connection accepted")
CHAL_RE = re.compile(r"challeng|status:40[0-9]|Join Error", re.I)


def accept_agreements(cookie):
    """Accept the updated agreements via API (same effect as tapping I Agree) — via the device tunnel."""
    base = "https://apis.roblox.com/user-agreements/v1/"
    try:
        s, t, _ = dev_http(base + "agreements-resolution/app", cookie)
        if s != 200:
            return "get%d" % s
        ids = [a["id"] for a in json.loads(t)]
        if not ids:
            return "none"
        body = json.dumps({"acceptances": [{"agreementId": i} for i in ids]})
        s, t, tk = dev_http(base + "acceptances", cookie, body)
        if s == 403 and tk:
            s, t, _ = dev_http(base + "acceptances", cookie, body, token=tk)
        s2, t2, _ = dev_http(base + "agreements-resolution/app", cookie)
        left = len(json.loads(t2)) if s2 == 200 else -1
        return "post%d left%d" % (s, left)
    except Exception as e:
        return "err:" + str(e)[:40]


def process(name, raw):
    rec = {"ts": time.strftime("%H:%M:%S"), "name": name}
    i = raw.find("_|WARNING")
    cookie = raw[i:] if i >= 0 else raw.strip()
    st, nm, uid, msg = dev_api_auth(cookie)
    rec["auth"] = "%s %s" % (st, nm or msg)
    if st != 200:
        rec["final"] = "auth_fail"
        return rec
    rec["uid"] = uid
    rec["agr"] = accept_agreements(cookie)
    build_db(cookie)
    inject_and_launch()
    lname, luid = appstorage_user()
    if (lname or "").lower() != name.lower():
        # slow VPN / slow first launch: the app may still be signing in — poll appStorage up to 75 s more
        t_w = time.time() + 75
        while time.time() < t_w and (lname or "").lower() != name.lower():
            time.sleep(5)
            lname, luid = appstorage_user()
    rec["login"] = lname or "none"
    if (lname or "").lower() != name.lower():
        rec["shot"] = shot("loginfail_%s.png" % name)
        rec["final"] = "login_fail"
        return rec
    hp = shot("home_%s.png" % name)
    # agreements accepted via API before launch; if the dialog still shows (API failed), tap I Agree as fallback
    if agree_dialog(hp):
        tap(576, 602); time.sleep(6)
    adb("shell", "logcat", "-c")
    adb("shell", "am", "start", "-a", "android.intent.action.VIEW", "-d", DEEP, PKG)
    t0 = time.time()
    joined = challenged = False
    while time.time() - t0 < 25:
        lc = logcat(400)
        if JOIN_RE.search(lc):
            joined = True; break
        if CHAL_RE.search(lc):
            challenged = True; break
        time.sleep(2)
    rec["first"] = "joined" if joined else ("challenged" if challenged else "unknown")
    tries = 0
    while not joined and tries < 6:
        tries += 1
        t1 = time.time()
        while time.time() - t1 < 60:
            if anr_dismiss():
                continue
            if challenge_ready(shot("chk_%s.png" % name)):
                break
            time.sleep(2)
        adb("shell", "logcat", "-c")
        hold()
        t2 = time.time()
        while time.time() - t2 < 90:
            if JOIN_RE.search(logcat(600)):
                joined = True
                break
            time.sleep(3)
        if joined:
            break
        # not joined -> close challenge (X 50,46) and re-open deep link for a fresh one
        tap(50, 46)
        time.sleep(1.5)
        adb("shell", "am", "start", "-a", "android.intent.action.VIEW", "-d", DEEP, "-p", PKG)
        time.sleep(8)
    rec["holds"] = tries
    if not joined:
        rec["shot"] = shot("gatefail_%s.png" % name)
        rec["final"] = "gate_fail"
        return rec
    t0 = time.time()
    found = False
    while time.time() - t0 < 180:
        p = shot("poll_%s.png" % name)
        if play_dialog_visible(p):
            found = True
            break
        if consent_visible(p):
            tap(851, 583)
            time.sleep(2.5)
            continue
        if webview_closable(p):
            tap(45, 46)
            time.sleep(2.5)
            continue
        if disconnected_dialog(p):
            tap(822, 534)
            time.sleep(4)
            continue
        time.sleep(2)
    rec["play_dialog"] = found
    if not found:
        rec["shot"] = shot("nodialog_%s.png" % name)
        rec["final"] = "no_play_dialog"
        return rec
    # in-world is reached before Adopt Me's own "Welcome ... Play!" welcome modal (world visible behind it) -
    # no in-game GUI clicks needed, the account is already in the experience
    time.sleep(2)
    s1 = shot("world_%s.png" % name)
    time.sleep(3)
    s2 = shot("final_%s.png" % name)
    rec["final"] = "joined_world"
    rec["shots"] = [s1, s2]
    return rec


def load_state():
    last = None
    for _ in range(30):
        try:
            with open(STATE, encoding="utf-8") as f:
                return json.load(f)
        except FileNotFoundError:
            return {}
        except Exception as e:  # a writer is swapping the file right now - retry, never return {}
            last = e
            time.sleep(0.2)
    raise RuntimeError("state unreadable: %r" % (last,))


def save_state(s):
    tmp = "%s.%d.tmp" % (STATE, os.getpid())
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(s, f, indent=1)
    last = None
    for _ in range(50):
        try:
            os.replace(tmp, STATE)
            return
        except Exception as e:  # WinError 5 while another worker is mid-read of STATE
            last = e
            time.sleep(0.2)
    raise RuntimeError("state replace failed: %r" % (last,))


def read_creds():
    out = []
    try:
        data = open(CREDS, encoding="utf-8").read()
    except (OSError, UnicodeDecodeError):
        # capcha_pull.py scp-replaces new_cookies.txt every tick; a read can hit a transient
        # PermissionError. Treat it as "no creds this pass" instead of crashing the worker.
        return []
    for line in data.splitlines():
        line = line.strip()
        if not line or ":" not in line:
            continue
        nm, raw = line.split(":", 1)
        out.append((nm.strip(), raw))
    return out


MAX_TRIES = 3


def try_claim(nm):
    """exclusive claim so parallel workers (one per emulator) don't grab the same account"""
    os.makedirs(CLAIMS, exist_ok=True)
    p = os.path.join(CLAIMS, nm + ".claim")
    try:
        with open(p, "x") as f:
            f.write(SERIAL + " " + time.strftime("%H:%M:%S"))
        return True
    except FileExistsError:
        pass
    # self-heal: a worker that dies between claim and record leaves the claim behind forever and
    # blocks the account for good -> steal claims older than CLAIM_STALE
    try:
        if CLAIM_STALE and time.time() - os.path.getmtime(p) > CLAIM_STALE:
            os.remove(p)
            with open(p, "x") as f:
                f.write(SERIAL + " " + time.strftime("%H:%M:%S"))
            return True
    except FileExistsError:
        return False
    except OSError:
        pass
    return False


def save_rec(nm, rec):
    lp = STATE + ".lock"
    got = False
    for _ in range(100):
        try:
            fd = os.open(lp, os.O_CREAT | os.O_EXCL)
            os.close(fd)
            got = True
            break
        except FileExistsError:
            try:  # lock left behind by a crashed worker - steal after 120 s
                if time.time() - os.path.getmtime(lp) > 120:
                    os.remove(lp)
                    continue
            except OSError:
                pass
            time.sleep(0.1)
    if not got:
        raise RuntimeError("state lock busy")
    try:
        st = load_state()
        st[nm] = rec
        save_state(st)
    finally:
        try:
            os.remove(lp)
        except OSError:
            pass


def main():
    watch = "--watch" in sys.argv
    import traceback
    while True:
        try:
            st = load_state()
            todo = []
            # newest-first: capcha_pull appends fresh locked accounts to the end of new_cookies.txt,
            # so reversed() makes the just-locked accounts the first thing the workers pick up.
            for n, r in reversed(read_creds()):
                prev = st.get(n)
                if prev is None:
                    todo.append((n, r, 0))
                elif prev.get("final") in ("gate_fail", "no_play_dialog", "login_fail") and prev.get("tries", 1) < MAX_TRIES:
                    todo.append((n, r, prev.get("tries", 1)))
            for nm, raw, prevtries in todo:
                if not try_claim(nm):
                    continue
                # tunnel guard: never solve over a dead tunnel or the host uplink (the worker owns the
                # device right now, so its own rotation does not collide with anything else)
                try:
                    ip0 = dev_ip()
                    if not ip0 or ip0 == host_ip():
                        print("tunnel guard: ip=%r -> rotate" % ip0, flush=True)
                        if not rotate_vpn("tunnel-guard"):
                            try:
                                os.remove(os.path.join(CLAIMS, nm + ".claim"))
                            except OSError:
                                pass
                            time.sleep(60)
                            break  # don't burn the whole todo on a broken tunnel; next pass retries
                except Exception:
                    traceback.print_exc()
                print("processing", nm, SERIAL, flush=True)
                try:
                    rec = process(nm, raw)
                except Exception:
                    traceback.print_exc()
                    try:
                        os.remove(os.path.join(CLAIMS, nm + ".claim"))
                    except OSError:
                        pass
                    continue
                try:
                    rec["tries"] = prevtries + 1
                    rec["w"] = SERIAL[-4:]
                    rec["ip"] = dev_ip()
                    rec["vpn"] = load_rot().get("host", "")
                    save_rec(nm, rec)
                    with open(RESULTS, "a", encoding="utf-8") as f:
                        f.write(json.dumps(rec) + "\n")
                    if rec.get("final") in ("gate_fail", "no_play_dialog", "login_fail"):
                        try:
                            os.remove(os.path.join(CLAIMS, nm + ".claim"))
                        except OSError:
                            pass
                    print(json.dumps(rec)[:600], flush=True)
                    maybe_rotate(rec)
                except Exception:
                    # never leave the claim behind on a bookkeeping error (that leaked 53 claims on 12-18)
                    traceback.print_exc()
                    try:
                        os.remove(os.path.join(CLAIMS, nm + ".claim"))
                    except OSError:
                        pass
                    continue
        except Exception:
            traceback.print_exc()
            time.sleep(5)
        if not watch:
            break
        time.sleep(5)


if __name__ == "__main__":
    main()
