"""Build one identity's pose-clip set from Pointing'04 head-pose photos.

Source : Pointing'04 (Gourier, Hall, Crowley) — 15 non-celebrity volunteers,
         93 photos each on a full yaw/pitch grid (384x288 jpg).
Output : <out>/<id>/{center,look_left,look_right,tilt_down,tilt_up,closer,sweep}.mp4
         — 12 s, 1280x720, 25 fps, each with a seeded handheld micro-shake.

Pose -> Pointing'04 (vertical, horizontal) degrees:
    center      (0, 0)
    look_left   (0, -30)   subject turns head to HIS left
    look_right  (0, +30)
    tilt_down   (-30, 0)
    tilt_up     (+30, 0)
    closer      center, zoomed crop (camera pushed in)
    sweep       alternating (0,-45) / (0,+45)

Usage:
    python identity_build.py --src identities_src/p04 --out identities p01 p02 ...
    (ids are 2-digit strings: the 'PersonneNN' folders)
"""
import argparse
import os
import re
import shutil
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handheld import handheld  # noqa: E402

W, H = 1280, 720
FPS = 25
DUR = 12.0
CROP = (0, 24, 384, 240)   # full width, head+shoulders, headroom above hair
CLOSER = (60, 40, 324, 188)  # 264x148 -> zoomed face

POSES = {
    'center': (0, 0),
    'look_left': (0, -30),
    'look_right': (0, 30),
    'tilt_down': (-30, 0),
    'tilt_up': (30, 0),
}


def _ffmpeg():
    exe = shutil.which('ffmpeg')
    if exe:
        return exe
    for p in (r'C:\Users\ADMIN\AppData\Local\hermes\tools\ffmpeg-9.0.1-win32-x64\bin\ffmpeg.exe',
              r'C:\agent-work\bin\ffmpeg.exe'):
        if os.path.exists(p):
            return p
    raise SystemExit('ffmpeg not found')


def _scan(folder):
    """(v,h) -> path for every jpg of one PersonneNN folder."""
    out = {}
    for fn in os.listdir(folder):
        m = re.match(r'personne\d{2}\d\d{2}([+-]\d+)([+-]\d+)\.jpg$', fn)
        if m:
            out[(int(m.group(1)), int(m.group(2)))] = os.path.join(folder, fn)
    return out


def _still(path, crop, out_png):
    im = Image.open(path).crop(crop).resize((W, H), Image.LANCZOS)
    im.save(out_png)


def _base_still(png, out_mp4):
    subprocess.run([_ffmpeg(), '-y', '-v', 'error', '-loop', '1', '-framerate', str(FPS),
                    '-i', png, '-t', str(DUR), '-vf', f'scale={W}:{H},format=yuv420p',
                    '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '20', out_mp4],
                   check=True)


def _base_sweep(png_l, png_r, out_mp4):
    a = cv2.imread(png_l)
    b = cv2.imread(png_r)
    n = int(DUR * FPS)
    blk = int(1.2 * FPS)
    p = subprocess.Popen([_ffmpeg(), '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24',
                          '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-an',
                          '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '20',
                          '-pix_fmt', 'yuv420p', out_mp4], stdin=subprocess.PIPE)
    for i in range(n):
        p.stdin.write((a if (i // blk) % 2 == 0 else b).tobytes())
    p.stdin.close()
    p.wait()


def build_one(src_root, out_root, pid, seed0=1000):
    folder = os.path.join(src_root, 'Personne' + pid)
    paths = _scan(folder)
    outdir = os.path.join(out_root, 'p' + pid)
    os.makedirs(outdir, exist_ok=True)
    tmp = os.path.join(outdir, '_tmp')
    os.makedirs(tmp, exist_ok=True)

    need = set(POSES.values()) | {(0, -45), (0, 45)}
    missing = [t for t in need if t not in paths]
    if missing:
        raise SystemExit(f'Personne{pid}: missing poses {missing}')

    def png(pose_name, key, crop=CROP):
        p = os.path.join(tmp, pose_name + '.png')
        _still(paths[key], crop, p)
        return p

    for pose in POSES:
        key = POSES[pose]
        st = png(pose, key)
        base = os.path.join(tmp, pose + '_base.mp4')
        _base_still(st, base)
        out = os.path.join(outdir, pose + '.mp4')
        handheld(base, out, seed=seed0 + int(pid) * 100 + list(POSES).index(pose),
                 amp_px=3.0, amp_deg=0.5, zoom=0.008)
        print(pose, os.path.getsize(out))

    # closer: zoomed center
    st = png('closer', (0, 0), crop=CLOSER)
    base = os.path.join(tmp, 'closer_base.mp4')
    _base_still(st, base)
    handheld(base, os.path.join(outdir, 'closer.mp4'),
             seed=seed0 + int(pid) * 100 + 5, amp_px=3.0, amp_deg=0.5, zoom=0.008)
    print('closer', os.path.getsize(os.path.join(outdir, 'closer.mp4')))

    # sweep: left-right alternation
    sl = png('sweep_l', (0, -45))
    sr = png('sweep_r', (0, 45))
    base = os.path.join(tmp, 'sweep_base.mp4')
    _base_sweep(sl, sr, base)
    handheld(base, os.path.join(outdir, 'sweep.mp4'),
             seed=seed0 + int(pid) * 100 + 6, amp_px=3.0, amp_deg=0.5, zoom=0.008)
    print('sweep', os.path.getsize(os.path.join(outdir, 'sweep.mp4')))
    shutil.rmtree(tmp, ignore_errors=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--src', default=os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                  'identities_src', 'p04'))
    ap.add_argument('--out', default=os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                  'identities'))
    ap.add_argument('ids', nargs='*', default=['01'])
    a = ap.parse_args()
    os.environ['PATH'] = os.path.dirname(_ffmpeg()) + os.pathsep + os.environ.get('PATH', '')
    for pid in a.ids:
        print('== Personne' + pid)
        build_one(a.src, a.out, pid)


if __name__ == '__main__':
    main()
