#!/usr/bin/env python3
"""pose_tracker.py — real-time Roblox/Persona pose-prompt tracker + identity injector.

Watches the LDPlayer screen (leidian2, adb 127.0.0.1:5559 on hoang9) about
once a second, classifies what the Persona SDK is asking for
(prompt_reader.py: center | closer | tilt_down | tilt_up | look_left |
look_right | sweep | unknown), and switches the WeCam virtual-camera playlist
to the matching clip of the *active identity set* (identities/<id>/).

The identity set is one real, non-celebrity person photographed at every head
direction (Pointing'04 — see identity_build.py) — same person for every pose,
which is what the SDK's multi-round flow expects.

Pose -> WeCam row (window at 452,204; hwnd 2229544; rows at x=560):
    center      y 342   clip_close_slow.mp4
    tilt_down   y 404   clip_down.mp4
    tilt_up     y 466   clip_up.mp4
    look_left   y 528   clipP.mp4
    look_right  y 590   clip_right.mp4

Gate screen (white "Let's make sure you're you" intro, pixel (360,360) pure
white) -> tap 360 1200 ("Get started").
Switch = click row (560,y) then its play button (735,y+10) — a dclick on the
row does not switch the playing item.

Usage:
    python pose_tracker.py --secs 240 [--line 3] [--log tracker_log.jsonl]
"""
import argparse
import base64
import json
import os
import subprocess
import sys
import time
import urllib.request

from PIL import Image, ImageChops, ImageStat

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import prompt_reader as pr  # noqa: E402

HOST = 'ADMIN@100.78.45.10'
KEY = 'handoff_agent_ed25519'
ADB = ('$env:ANDROID_ADB_SERVER_PORT="5038"; & "C:\\agent-work\\platform-tools\\adb.exe" '
       '-s 127.0.0.1:5559 ')
SCR = os.path.join(HERE, '_tracker')
os.makedirs(SCR, exist_ok=True)

FAST = 'http://127.0.0.1:8765'   # h9srv.py on hoang9, reached over an SSH -L 8765 tunnel
_FAST_OK = None                  # None=untried, True=tunnel works, False=ssh fallback only

ROW = {'center': 342, 'tilt_down': 404, 'tilt_up': 466, 'look_left': 528, 'look_right': 590}
GATE_PIXEL = (360, 360)
GATE_TAP = (360, 1200)
SWITCH_RESWITCH_AFTER = 8.0
GATE_TPL_PATH = os.path.join(HERE, 'shots', 'KR0.png')
_GATE_TPL = None


def gate_score(im):
    """Mean-abs-diff (0-255) of a 72x128 gray thumbnail against the known gate screen.

    White-background screens are not all the gate: the Persona end-of-sequence
    screen is white too (score >~ 19), the real gate scores <~ 10.
    """
    global _GATE_TPL
    if _GATE_TPL is None:
        _GATE_TPL = Image.open(GATE_TPL_PATH).convert('L').resize((72, 128))
    g = im.convert('L').resize((72, 128))
    return ImageStat.Stat(ImageChops.difference(g, _GATE_TPL)).mean[0]


def ps(cmd, timeout=240):
    """Run PowerShell on hoang9: h9srv /ps over the SSH tunnel (fast) else ssh -EncodedCommand."""
    pre = '[Console]::OutputEncoding=[System.Text.Encoding]::UTF8; '
    b = base64.b64encode((pre + cmd).encode('utf-16-le')).decode()
    global _FAST_OK
    if _FAST_OK is not False:
        try:
            req = urllib.request.Request(FAST + '/ps', data=b.encode(), method='POST')
            with urllib.request.urlopen(req, timeout=timeout) as r:
                _FAST_OK = True
                return r.read().decode('utf-8', 'replace')
        except Exception:
            _FAST_OK = False
    r = subprocess.run(
        f'ssh -o ConnectTimeout=12 -o BatchMode=yes -i ~/.ssh/{KEY} {HOST} '
        f'powershell -NoProfile -EncodedCommand {b}',
        shell=True, capture_output=True, timeout=timeout)
    return (r.stdout or b'').decode('utf-8', 'replace')


def fastshot():
    """screencap: h9srv /shot over the tunnel (≈0.8 s) else base64 back over ssh."""
    global _FAST_OK
    if _FAST_OK is not False:
        try:
            req = urllib.request.Request(FAST + '/shot', data=b'', method='POST')
            with urllib.request.urlopen(req, timeout=60) as r:
                data = r.read()
            if data[:8] == b'\x89PNG\r\n\x1a\n':
                _FAST_OK = True
                p = os.path.join(SCR, 'q.png')
                with open(p, 'wb') as f:
                    f.write(data)
                return Image.open(p).convert('RGB')
        except Exception:
            _FAST_OK = False
    cmd = (r'$env:ANDROID_ADB_SERVER_PORT="5038"; cmd /c "C:\agent-work\platform-tools\adb.exe '
           r'-s 127.0.0.1:5559 exec-out screencap -p > C:\agent-work\_shots\q.png"; '
           r'[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\agent-work\_shots\q.png"))')
    out = ps(cmd, 60)
    lines = [l.strip() for l in out.splitlines() if len(l.strip()) > 2000]
    p = os.path.join(SCR, 'q.png')
    with open(p, 'wb') as f:
        f.write(base64.b64decode(lines[-1]))
    return Image.open(p).convert('RGB')


def tap(x, y):
    ps(ADB + 'shell input tap %d %d' % (x, y), 30)


def switch_row(row_y):
    """WeCam: click the playlist row, then its play button, via the win9 task."""
    acts = ('start C:\\agent-work\\wm2.cmd\nsleep 1300\nclick 560 %d\nsleep 250\n'
            'click 735 %d\n' % (row_y, row_y + 10))
    b = base64.b64encode(acts.encode()).decode()
    ps("$b=[Convert]::FromBase64String('%s'); "
       "[IO.File]::WriteAllText('C:\\\\agent-work\\\\win9.actions.txt',"
       "[Text.Encoding]::ASCII.GetString($b)); Start-ScheduledTask win9" % b, 30)
    time.sleep(2.6)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--secs', type=float, default=240)
    ap.add_argument('--line', type=int, default=None, help='probe this line of the 100-set afterwards')
    ap.add_argument('--log', default=os.path.join(HERE, 'tracker_log.jsonl'))
    ap.add_argument('--quiet', action='store_true')
    a = ap.parse_args()

    t0 = time.time()
    last = None
    last_switch = 0.0
    it = 0
    while time.time() - t0 < a.secs:
        try:
            im = fastshot()
        except Exception as e:  # noqa: BLE001
            print('shot error', e, flush=True)
            time.sleep(1.0)
            continue
        it += 1

        if im.getpixel(GATE_PIXEL) == (255, 255, 255):
            gs = gate_score(im)
            if gs < 10:
                tap(*GATE_TAP)
                rec = {'t': round(time.time() - t0, 1), 'it': it, 'cls': 'gate', 'act': 'gate-tap'}
                last = None
            else:
                im.save(os.path.join(SCR, 'white_other_%d.png' % it))
                rec = {'t': round(time.time() - t0, 1), 'it': it, 'cls': 'white-other',
                       'gate_score': round(float(gs), 1), 'act': 'stop'}
                with open(a.log, 'a', encoding='utf-8') as f:
                    f.write(json.dumps(rec) + '\n')
                if not a.quiet:
                    print(json.dumps(rec), flush=True)
                print('non-gate white screen -> stopped; saved white_other_%d.png' % it, flush=True)
                break
        else:
            cls, sc = pr.classify(im)
            act = 'none'
            if cls in ROW:
                if cls != last or (time.time() - last_switch) > SWITCH_RESWITCH_AFTER:
                    switch_row(ROW[cls])
                    last = cls
                    last_switch = time.time()
                    act = 'switch'
            else:
                im.save(os.path.join(SCR, 'unknown_%d.png' % it))
            rec = {'t': round(time.time() - t0, 1), 'it': it, 'cls': cls,
                   'score': round(float(sc), 3), 'act': act}

        with open(a.log, 'a', encoding='utf-8') as f:
            f.write(json.dumps(rec) + '\n')
        if not a.quiet:
            print(json.dumps(rec), flush=True)
        time.sleep(0.5)

    print('loop done (%d iters, %.0f s)' % (it, time.time() - t0), flush=True)

    if a.line:
        import facelock_pipeline as fp
        u, pw, tok = fp.read_triplet(a.line)
        txt = fp.probe_token(tok)
        print('probe line %d: %s' % (a.line, fp.classify(txt)))


if __name__ == '__main__':
    main()
