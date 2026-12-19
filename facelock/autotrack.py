#!/usr/bin/env python3
"""autotrack.py — automatic Roblox/Persona liveness instruction tracker + asset injector.

Reads the live instruction from the LDPlayer screen about once a second:

    pose prompt   prompt_reader.classify(im)  -> center | tilt_down | tilt_up | look_left | look_right
    toast hint    the pill above the preview -> "Move closer to the camera" | "Center yourself on the screen"

and serves the matching asset from the active identity set through the WeCam
virtual-camera playlist:

    pose only              -> p_<pose>.mp4    (180-degree camera-flip already baked in)
    pose + "Move closer"   -> p_<pose>_z.mp4  (same pose, slow zoom-in 1.00 -> 1.32 over 4 s, then hold)
    white gate screen      -> tap "Get started"
    white screen (not gate)-> Persona end-of-sequence -> stop

WeCam playlist rows (window at 452,204 on hoang9; x=560, play button x=735):
    center 342  clip_close_slow.mp4      tilt_down 404  clip_down.mp4
    tilt_up 466  clip_up.mp4             look_left 528  clipP.mp4
    look_right 590  clip_right.mp4

Before switching a row the script copies the chosen p_<pose>[_z].mp4 over that
row's file (C:\\agent-work on hoang9).

CLI log (stdout + autotrack.log):
    [12:01:33] instruction="tilt_up + move closer"  asset=p_tilt_up_z.mp4  row=466  act=switch
    [12:01:36] instruction="tilt_up"                asset=p_tilt_up.mp4    row=466  act=switch

Usage:
    python autotrack.py --secs 300 [--line 16]
"""
import argparse
import base64
import os
import random
import sys
import time
import urllib.request
import zlib

from PIL import Image, ImageChops, ImageStat

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import prompt_reader as pr  # noqa: E402
import pose_tracker as pt  # noqa: E402

ROW = {  # pose -> (row_y, playlist row file)
    'center': (342, 'clip_close_slow.mp4'),
    'tilt_down': (404, 'clip_down.mp4'),
    'tilt_up': (466, 'clip_up.mp4'),
    'look_left': (528, 'clipP.mp4'),
    'look_right': (590, 'clip_right.mp4'),
}
RESWITCH_AFTER = 10.0       # WeCam auto-advances a 12 s clip -> re-seek before that
PREVIEW_BOX = (172, 190, 548, 570)
FROZEN_AFTER = 12.0         # seconds of a static preview before the watchdog kicks in
DEFAULT_UID = '12133813837'  # line 16 MarketCyber

TOAST_BAND = (170, 520)       # rows searched for the toast pill (720x1280 screen)
TOAST_THRESH = 0.65
_TOAST = {}


def toast_class(im):
    """'closer' | 'center' | None — what the toast pill over the preview says.

    cv2.matchTemplate over the preview band: the pill moves with the layout,
    a fixed-crop diff missed it (it sits lower now, around y 397-443).
    """
    import cv2
    import numpy as np
    if not _TOAST:
        for k, fn in (('closer', 'toast_closer.png'), ('center', 'toast_center.png')):
            _TOAST[k] = cv2.imread(os.path.join(HERE, 'prompt_templates', fn), 0)
    a = cv2.cvtColor(np.asarray(im.convert('RGB')), cv2.COLOR_RGB2GRAY)[TOAST_BAND[0]:TOAST_BAND[1]]
    best, bestk = 0.0, None
    for k, t in _TOAST.items():
        m = float(cv2.matchTemplate(a, t, cv2.TM_CCOEFF_NORMED).max())
        if m > best:
            best, bestk = m, k
    return bestk if best >= TOAST_THRESH else None


def logline(path, text):
    line = '[%s] %s' % (time.strftime('%H:%M:%S'), text)
    print(line, flush=True)
    with open(path, 'a', encoding='utf-8') as f:
        f.write(line + '\n')


def win9(text):
    """Queue a win9.ps1 action list (click/bring/start/sleep) and run the task."""
    b = base64.b64encode(text.encode()).decode()
    pt.ps("$b=[Convert]::FromBase64String('%s'); "
          "[IO.File]::WriteAllText('C:\\\\\\\\agent-work\\\\\\\\win9.actions.txt',"
          "[Text.Encoding]::ASCII.GetString($b)); Start-ScheduledTask win9" % b, 30)


_HW = None


def ldplayer_hwnd():
    """LDPlayer's native window handle (via win9 'list'); cached — it never changes mid-run."""
    global _HW
    if _HW is None:
        win9('list')
        time.sleep(3.5)
        out = pt.ps(r'Get-Content C:\agent-work\win9.log -Raw', 30)
        for line in out.splitlines():
            if '|leidian2|' in line:
                try:
                    _HW = int(line.split('|')[0].strip())
                    break
                except ValueError:
                    pass
    return _HW


def accept_dialog():
    """Bring the LDPlayer window to front and click 'Turn on Camera' (1030,570).

    The LDPlayer camera-permission dialog is a NATIVE window on top of the
    emulator, so adb screenshots don't show it — but the app's camera stays
    frozen until it is clicked (the phone screen behind shows the prompt).
    """
    hw = ldplayer_hwnd()
    if hw:
        win9('bring %d\nsleep 300\nclick 1030 570\nsleep 300' % hw)
        time.sleep(1.2)


def restart_ldplayer(uid):
    """The only thing that un-freezes the emulator-side camera preview."""
    global _HW
    _HW = None                      # the LDPlayer window handle changes across restarts
    pt.ps(r'& "C:\LDPlayer\LDPlayer9\ldconsole.exe" quit --name leidian2', 60)
    time.sleep(8)
    win9('start C:\\agent-work\\launch2.cmd')
    time.sleep(35)
    for _ in range(10):
        pt.ps(pt.ADB + 'connect 127.0.0.1:5559', 30)
        d = pt.ps(pt.ADB + 'devices', 30)
        if 'device' in d and 'offline' not in d:
            break
        pt.ps(pt.ADB + 'disconnect 127.0.0.1:5559', 20)
        time.sleep(2)
    for _ in range(15):
        if pt.ps(pt.ADB + 'shell getprop sys.boot_completed', 20).strip() == '1':
            break
        time.sleep(3)
    pt.ps(pt.ADB + 'shell su 0 sh /sdcard/vkdis.sh', 30)
    pt.ps(pt.ADB + 'shell settings put global http_proxy 127.0.0.1:18080', 20)
    pt.ps(pt.ADB + 'reverse tcp:18080 tcp:18080', 20)
    pt.ps(pt.ADB + 'shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1', 30)
    time.sleep(13)
    pt.ps(pt.ADB + 'shell am start -a android.intent.action.VIEW -d '
                   '"roblox://navigation/account_unlock?user_id=%s"' % uid, 40)
    time.sleep(9)


_COPIED = {}
_WC = None


def wecam_hwnd():
    """WeCam's window handle (from a win9 'list'); cached for the run."""
    global _WC
    if _WC is None:
        win9('list')
        time.sleep(3.0)
        out = pt.ps(r'Get-Content C:\agent-work\win9.log -Raw', 30)
        for line in out.splitlines():
            if '|WeCam' in line:
                try:
                    _WC = int(line.split('|')[0].strip())
                    break
                except ValueError:
                    pass
    return _WC


def hkey(n):
    """WeCam system hotkey Ctrl+Shift+<n> -> play item n of the video list (via h9srv)."""
    try:
        req = urllib.request.Request(pt.FAST + '/key', data=str(n).encode(), method='POST')
        urllib.request.urlopen(req, timeout=10).read()
    except Exception as e:  # noqa: BLE001
        print('hkey error', e, flush=True)


_VAR = {}
_SEED = ['']


def serve(pose, closer):
    """Copy the asset over the row file (if changed), then hotkey WeCam to that item.

    WeCam 2.5.4 has no scripting API but registers system hotkeys: Ctrl+Shift+N
    plays the Nth item of the video list (n = ROW order). No window bring/click.
    """
    row_y, rowfile = ROW[pose]
    # sticky variant: chosen once per pose per run, never re-rolled on a re-serve
    # (a/b have different ramp timing, so re-rolling looked like "image keeps
    #  changing while the prompt is unchanged")
    v = _VAR.setdefault(pose, 'ab'[zlib.crc32((_SEED[0] + '|' + pose).encode()) & 1])
    asset = 'p_%s%s_%s.mp4' % (pose, '_z' if closer else '', v)
    script = ''
    if _COPIED.get(rowfile) != asset:
        script += 'Copy-Item C:\\agent-work\\%s C:\\agent-work\\%s -Force' % (asset, rowfile)
        _COPIED[rowfile] = asset
    if script:
        pt.ps(script, 30)
    hkey(list(ROW).index(pose) + 1)
    return asset, row_y


_DBG = {'n': 0, 'dir': None}


def dbgshot(im, tag):
    """Save the event frame so every step can be audited screenshot by screenshot."""
    try:
        d = _DBG.get('dir')
        if not d:
            d = os.path.join(HERE, 'dbg')
            os.makedirs(d, exist_ok=True)
            _DBG['dir'] = d
        _DBG['n'] += 1
        fn = '%03d_%s_%s.png' % (_DBG['n'], time.strftime('%H%M%S'), tag)
        im.convert('RGB').save(os.path.join(d, fn))
        return fn
    except Exception as e:  # noqa: BLE001
        print('dbgshot error', e, flush=True)
        return ''


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--secs', type=float, default=600)
    ap.add_argument('--uid', default=DEFAULT_UID)
    ap.add_argument('--line', type=int, default=None, help='probe this line of the 100-set afterwards')
    ap.add_argument('--log', default=os.path.join(HERE, 'autotrack.log'))
    a = ap.parse_args()
    _SEED[0] = str(a.uid)

    # pre-warm: overwrite every row file with the current person's "a" variant so no
    # stale (previous-identity / previous-framing) clip can linger in an unserved row
    warm = []
    for pose in ROW:
        rf = ROW[pose][1]
        asset = 'p_%s_a.mp4' % pose
        warm.append('Copy-Item C:\\agent-work\\%s C:\\agent-work\\%s -Force' % (asset, rf))
        _COPIED[rf] = asset
    try:
        pt.ps('; '.join(warm), 60)
    except Exception:
        pass

    _DBG['dir'] = os.path.join(HERE, 'dbg_' + time.strftime('%H%M%S'))
    try:
        os.makedirs(_DBG['dir'], exist_ok=True)
    except Exception:
        pass
    t0 = time.time()
    cur = None
    zoomed = {}                      # pose -> True once 'move closer' was seen (latch, no oscillating back)
    last_switch = 0.0
    last_holdshot = 0.0
    last_suc = 0.0
    cur_since = 0.0
    prev = None
    frozen_since = None
    errs = 0
    unk = 0
    wo = 0
    last_rev = 0
    while time.time() - t0 < a.secs:
        if time.time() - last_rev > 60:
            try:
                pt.ps(pt.ADB + 'reverse tcp:18080 tcp:18080', 20)
            except Exception:
                pass
            last_rev = time.time()
        try:
            im = pt.fastshot()
        except Exception as e:  # noqa: BLE001
            print('shot error', e, flush=True)
            errs += 1
            if errs >= 5:
                logline(a.log, 'watchdog: %d shot errors -> restarting emulator' % errs)
                restart_ldplayer(a.uid)
                errs = 0
                prev = None
                frozen_since = None
                cur = None
            time.sleep(1.0)
            continue
        errs = 0

        # ---- watchdog: a static preview crop means the LDPlayer camera stalled
        crop = im.crop(PREVIEW_BOX).convert('L')
        if prev is not None:
            d = ImageStat.Stat(ImageChops.difference(crop, prev)).mean[0]
            st = ImageStat.Stat(crop).stddev[0]
            # a stalled camera is a SOLID fill (std ~3), not merely a still frame:
            # the "hold" poses are intentionally motionless and must not restart the emulator
            if d < 0.05 and st < 8.0:
                frozen_since = frozen_since or time.time()
                if time.time() - frozen_since > FROZEN_AFTER:
                    logline(a.log, 'watchdog: preview frozen %.0fs (std %.1f) -> restarting emulator'
                            % (time.time() - frozen_since, st))
                    restart_ldplayer(a.uid)
                    frozen_since = None
                    prev = None
                    cur = None
                    continue
            else:
                frozen_since = None
        prev = crop

        if im.getpixel(pt.GATE_PIXEL) == (255, 255, 255):
            gs = pt.gate_score(im)
            if gs < 10:
                wo = 0
                f = dbgshot(im, 'gate')
                pt.tap(*pt.GATE_TAP)
                cur = None
                zoomed.clear()
                logline(a.log, 'instruction="gate intro"  act=tap "Get started"  gs=%.1f shot=%s' % (gs, f))
                time.sleep(0.8)
                accept_dialog()          # Roblox re-asks for the camera every time
                try:
                    dbgshot(pt.fastshot(), 'gate_after')
                except Exception:
                    pass
                prev = None
                frozen_since = None
            else:
                wo += 1
                if wo >= 4:
                    # gate template is loose while the page animates in: tap
                    # "Get started" and keep going instead of stopping
                    f = dbgshot(im, 'gate_loose')
                    logline(a.log, 'instruction="gate intro?"  act=tap "Get started" (loose)  gs=%.1f shot=%s' % (gs, f))
                    pt.tap(*pt.GATE_TAP)
                    cur = None
                    zoomed.clear()
                    wo = 0
                    time.sleep(0.8)
                    accept_dialog()
                    prev = None
                    frozen_since = None
        else:
            wo = 0
            if ImageStat.Stat(im.convert('L')).mean[0] > 245:
                # 'Success' fade overlay: the heading is washed out and the
                # classifier misreads it (logged tilt_up at 02:31:31) -> wait it out
                if time.time() - last_suc > 5:
                    last_suc = time.time()
                    f = dbgshot(im, 'success')
                    logline(a.log, 'instruction="success/white screen"  act=none (wait)  shot=%s' % f)
                if cur:                       # that pose was accepted: drop its zoom latch
                    zoomed.pop(cur[0], None)  # (2-way zoom) and force a fresh switch next prompt
                    cur = None
                time.sleep(0.25)
                continue
            pose, sc = pr.classify(im)
            if toast_class(im) == 'closer':
                zoomed[pose] = True          # latch: keep the zoomed twin for this pose
            closer = zoomed.get(pose, False)
            if pose in ROW:
                unk = 0
                if (pose, closer) != cur:
                    # confirm on a second frame: the prompt text animates for
                    # ~0.3 s when it changes, so a single read can catch the
                    # old or a garbled line ("said right but it was tilt down")
                    time.sleep(0.10)
                    p2, _ = pr.classify(pt.fastshot())
                    if p2 != pose:
                        continue
                    asset, row_y = serve(pose, closer)
                    cur = (pose, closer)
                    cur_since = time.time()
                    last_switch = time.time()
                    instr = pose + (' + move closer' if closer else '')
                    try:                       # audit the read: score + margin
                        t = pr.load_templates(); v = pr.feat(im)
                        ds = sorted(sum(abs(x - y) for x, y in zip(v, tk)) / (len(v) * 255.0)
                                    for tk in t.values())
                        marg = ds[1] - ds[0] if len(ds) > 1 else 0.0
                        _pair = ('look_left', 'look_right') if pose.startswith('look_') else ('tilt_up', 'tilt_down')
                        wt = {k: v for k, v in pr.load_word_templates().items() if k in _pair}
                        w = pr.wordfeat(im)
                        dw = sorted(sum(abs(a2 - b2) for a2, b2 in zip(w, wt[k])) / (len(w) * 255.0) for k in wt)
                        wm = dw[1] - dw[0] if len(dw) > 1 else 0.0
                    except Exception:
                        marg = -1.0; wm = -1.0
                    f = dbgshot(im, 'pl_' + pose + ('_z' if closer else ''))
                    logline(a.log, 'instruction="%-22s"  asset=%-18s row=%d  act=switch'
                            '  sc=%.3f m=%.3f wm=%.3f shot=%s' % (instr, asset, row_y, sc, marg, wm, f))
                elif (time.time() - last_switch) > RESWITCH_AFTER:
                    held = time.time() - cur_since
                    if closer and held > 45:
                        # zoomed twin held 45 s without acceptance -> drop the latch
                        # and retry the plain clip (was: zoom stayed on forever)
                        zoomed.pop(pose, None)
                        closer = False
                        asset, row_y = serve(pose, False)
                        cur = (pose, False)
                        last_switch = time.time()
                        f = dbgshot(im, 'auto_unz_' + pose)
                        logline(a.log, 'instruction="%-22s"  asset=%-18s row=%d  act=auto-unzoom (held %.0fs)  shot=%s'
                                % (pose, asset, row_y, held, f))
                    elif not closer and held > 18:
                        # held on the plain clip >18 s without being accepted ->
                        # escalate to the zoomed twin (center only completed
                        # when the face was bigger: 02:37:41 z -> success 9 s)
                        zoomed[pose] = True
                        closer = True
                        asset, row_y = serve(pose, True)
                        cur = (pose, True)
                        last_switch = time.time()
                        f = dbgshot(im, 'auto_z_' + pose)
                        logline(a.log, 'instruction="%-22s"  asset=%-18s row=%d  act=auto-zoom (held %.0fs)  shot=%s'
                                % (pose, asset, row_y, time.time() - cur_since, f))
                    else:
                        serve(pose, closer)      # keep the clip from auto-advancing
                        last_switch = time.time()
                        if time.time() - last_holdshot > 30:
                            last_holdshot = time.time()
                            f = dbgshot(im, 'hold_' + pose + ('_z' if closer else ''))
                            logline(a.log, 'instruction="%-22s"  act=hold  shot=%s' % (pose, f))
            else:
                unk += 1
                if unk == 4:
                    accept_dialog()          # maybe a camera-permission dialog is blocking
        time.sleep(0.3)

    logline(a.log, 'loop done (%.0f s)' % (time.time() - t0))

    if a.line:
        import facelock_pipeline as fp
        _u, _pw, tok = fp.read_triplet(a.line)
        print('probe line %d: %s' % (a.line, fp.classify(fp.probe_token(tok))))


if __name__ == '__main__':
    main()
