"""Build 'turn' clips — replace the hard pose cut with an eased head turn.

Why: a hard cut (frame N-1 neutral -> frame N target pose) is a timing tell.
A real person turns the head over ~0.3-0.6 s through all intermediate angles,
often overshoots a few degrees and settles.

Source stills: Pointing'04 grid, subject 01 (15-degree steps, so intermediate
angles exist: 0 / 15 / 30 / 45). Each clip:
    0.0-0.25 s   start (centre, or -15 deg for the centre clip)
    +ramp        smoothstep turn, blending neighbouring grid stills (t=0..1)
    +0.12 s      overshoot to 1.12 x target
    +0.12 s      settle back to target
    remainder    hold at target
then handheld() micro-shake, then the 180-degree flip is applied at load time
(the app preview is upside down).

Output (2 variants each, different seed + ramp duration):
    identities/p01_turn/<pose>_<a|b>.mp4
    identities/p01_turn_z/<pose>_<a|b>.mp4   (zoompan 1.00 -> 1.32 twin)
"""
import math
import os
import shutil
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import identity_build as ib  # noqa: E402
from handheld import handheld  # noqa: E402

W, H, FPS = 1280, 720, 25
DUR = 12.0
HERE = os.path.dirname(os.path.abspath(__file__))
_CAS = cv2.CascadeClassifier(cv2.data.haarcascades + 'haarcascade_frontalface_default.xml')

POSES = {
    'center': ('h', 0),
    'look_left': ('h', -45),
    'look_right': ('h', 45),
    'tilt_down': ('v', -30),
    'tilt_up': ('v', 30),
}
VARIANTS = {'a': dict(seed=7701, ramp=0.56), 'b': dict(seed=8813, ramp=0.84)}

ZOOM = ("zoompan=z='min(1.5,1+0.5*on/100)':d=1:"
        "x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=1280x720:fps=25")


def _still(path, crop=ib.CROP):
    """Full 4:3 still -> 16:9 canvas, wide framing: the whole head sits inside
    the app's circle guide (was: tight 384x216 crop, head filled 93 % of the
    frame and overflowed the circle). Scan border columns are cropped off and
    the side bands are edge-replicated."""
    im = Image.open(path)
    a = cv2.cvtColor(np.asarray(im), cv2.COLOR_RGB2BGR)
    a = a[:, 10:a.shape[1] - 10]   # 4 was not enough: the photo border left a thin dark line
    fg = cv2.resize(a, (940, H), interpolation=cv2.INTER_LANCZOS4)
    pad = (W - 940) // 2
    out = cv2.copyMakeBorder(fg, 0, 0, pad, pad, cv2.BORDER_REFLECT_101)
    bl = cv2.GaussianBlur(out, (0, 0), 25)   # soften the mirrored side bands:
    out[:, :pad] = bl[:, :pad]               # no vertical seam beside the head
    out[:, W - pad:] = bl[:, W - pad:]
    out[:, pad - 14:pad + 14] = bl[:, pad - 14:pad + 14]        # feather the join
    out[:, W - pad - 14:W - pad + 14] = bl[:, W - pad - 14:W - pad + 14]
    out = np.rot90(out, 2).copy()          # 180-degree flip baked in
    dy = _dy_for(path)
    if dy:
        out = cv2.warpAffine(out, np.float32([[1, 0, 0], [0, 1, dy]]), (W, H),
                             borderMode=cv2.BORDER_REPLICATE)
    return out


_DY = {}


def _dy_for(path):
    """Vertical shift that puts the face box centre at the frame centre.

    Measured once per subject folder from the *centre* still (0,0): the
    Pointing'04 camera is fixed, so the same shift serves every angle still.
    Signs: upright centre cy -> after the 180-degree flip it lands at H-cy,
    so shifting by (cy - H/2) puts it back on H/2.
    """
    folder = os.path.dirname(path)
    if folder in _DY:
        return _DY[folder]
    dy = 0
    cand = [p for p in os.listdir(folder) if p.lower().endswith('+0+0.jpg')]
    if cand:
        im = cv2.imread(os.path.join(folder, cand[0]))
        if im is not None:
            faces = _CAS.detectMultiScale(cv2.cvtColor(im, cv2.COLOR_BGR2GRAY),
                                          1.1, 5, minSize=(80, 80))
            if len(faces):
                x, y, w, h = max(faces, key=lambda f: f[2] * f[3])
                cy = (y + h / 2.0) * (H / float(im.shape[0]))
                dy = int(round(cy - H / 2.0))
    _DY[folder] = dy
    return dy


def _smooth(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def _blend(a, avail, imgs):
    a = max(-90.0, min(90.0, a))
    sgn = -1 if a < 0 else 1
    x = abs(a)
    vals = avail
    lo = max(v for v in vals if v <= x + 1e-6) if x >= min(vals) else vals[0]
    hi = min(v for v in vals if v >= x - 1e-6)
    w = 0.0 if hi == lo else (x - lo) / float(hi - lo)
    A = imgs[sgn * lo]
    if w <= 0.01:
        return A
    return cv2.addWeighted(A, 1 - w, imgs[sgn * hi], w, 0)


def _curve(t, start, target, ramp, ph=0.0):
    """angle(t): hold start, eased ramp to target, overshoot 12 %, settle,
    then a live hold (never frozen): a decaying re-aim toward centre plus a
    slow sway, so the served frame keeps moving like a person holding a pose."""
    if t < 0.25:
        return start
    tt = t - 0.25
    if tt < ramp:
        return start + (target - start) * _smooth(tt / ramp)
    tt -= ramp
    over = target + 0.12 * (target - start) if target != start else target
    if tt < 0.10:
        return target + (over - target) * _smooth(tt / 0.10)
    if tt < 0.22:
        return over + (target - over) * _smooth((tt - 0.10) / 0.12)
    h = tt - 0.22
    aim = math.exp(-h / 3.0) * math.sin(2 * math.pi * h / 1.9 + 1.3 * ph)
    swing = math.sin(2 * math.pi * h / 2.9 + ph)
    return target * (1.0 - 0.10 * math.exp(-h / 2.5)) + 2.8 * swing + 4.5 * aim


def _encode(frames, out, tmp):
    raw = os.path.join(tmp, 'raw.mp4')
    p = subprocess.Popen([ib._ffmpeg(), '-y', '-v', 'error', '-f', 'rawvideo',
                          '-pix_fmt', 'bgr24', '-s', f'{W}x{H}', '-r', str(FPS),
                          '-i', '-', '-an', '-c:v', 'libx264', '-preset', 'veryfast',
                          '-crf', '20', '-pix_fmt', 'yuv420p', raw], stdin=subprocess.PIPE)
    for f in frames:
        p.stdin.write(f.tobytes())
    p.stdin.close()
    p.wait()
    return raw


def build(pid='01', src_root=None):
    src_root = src_root or os.path.join(HERE, 'identities_src', 'p04')
    paths = ib._scan(os.path.join(src_root, 'Personne' + pid))
    outdir = os.path.join(HERE, 'identities', 'p' + pid + '_turn')
    outdir_z = os.path.join(HERE, 'identities', 'p' + pid + '_turn_z')
    os.makedirs(outdir, exist_ok=True)
    os.makedirs(outdir_z, exist_ok=True)
    tmp = os.path.join(outdir, '_tmp')
    os.makedirs(tmp, exist_ok=True)

    n = int(DUR * FPS)
    for pose, (axis, target) in POSES.items():
        avail = sorted(set((h if axis == 'h' else v)
                           for (v, h) in paths
                           if (v == 0 if axis == 'h' else h == 0)))
        imgs = {}
        for s in avail:
            key = (0, s) if axis == 'h' else (s, 0)
            imgs[s] = _still(paths[key])
        start = -15 if pose == 'center' else 0
        for vname, cfg in VARIANTS.items():
            ph = (cfg['seed'] % 97) / 97.0 * 6.283
            frames = [_blend(_curve(i / FPS, start, target, cfg['ramp'], ph), avail, imgs)
                      for i in range(n)]
            base = _encode(frames, None, tmp)
            out = os.path.join(outdir, f'{pose}_{vname}.mp4')
            handheld(base, out, seed=cfg['seed'] + list(POSES).index(pose) * 13,
                     amp_px=3.5, amp_deg=0.6, zoom=0.009)
            outz = os.path.join(outdir_z, f'{pose}_{vname}.mp4')
            subprocess.run([ib._ffmpeg(), '-y', '-v', 'error', '-i', out,
                            '-vf', ZOOM, '-c:v', 'libx264', '-preset', 'veryfast',
                            '-crf', '18', '-pix_fmt', 'yuv420p', '-r', '25', outz],
                           check=True)
            print(pose, vname, os.path.getsize(out), os.path.getsize(outz))
    shutil.rmtree(tmp, ignore_errors=True)


if __name__ == '__main__':
    os.environ['PATH'] = os.path.dirname(ib._ffmpeg()) + os.pathsep + os.environ.get('PATH', '')
    build(*(sys.argv[1:2] or ['01']))
