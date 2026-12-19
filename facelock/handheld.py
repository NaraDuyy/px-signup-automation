"""Handheld-camera simulation for liveness feed clips.

Problem: a tripod-perfect clip (static framing, zero shake) is itself a
liveness signal *against* us — real selfie video always has micro-jitter from
the hand holding the phone.  This warp adds a smooth random walk in
translation + rotation + zoom breathing, per frame (sub-pixel, seeded).

Usage:
    python handheld.py SRC OUT [--seed N] [--amp-px 4] [--amp-deg 0.7] [--zoom 0.01]
"""
import argparse
import subprocess
import sys

import cv2
import numpy as np


def _smooth(x, k):
    """Box-smooth a 1D signal twice (≈ gaussian) → slow drift, no white noise."""
    if k < 2:
        return x
    ker = np.ones(k) / k
    for _ in range(2):
        x = np.convolve(x, ker, mode='same')
    return x


def handheld(src, out, seed=0, amp_px=4.0, amp_deg=0.7, zoom=0.01):
    rng = np.random.default_rng(seed)
    cap = cv2.VideoCapture(src)
    if not cap.isOpened():
        raise SystemExit('cannot open ' + src)
    fps = cap.get(cv2.CAP_PROP_FPS) or 25
    n = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    ok, fr = cap.read()
    if not ok:
        raise SystemExit('no frames')
    h, w = fr.shape[:2]

    # smooth random walks (0.4 s correlation)
    k = max(2, int(fps * 0.4))
    tx = _smooth(rng.normal(0, 1, n), k) * amp_px
    ty = _smooth(rng.normal(0, 1, n), k) * amp_px
    rot = _smooth(rng.normal(0, 1, n), k) * amp_deg
    zm = _smooth(rng.normal(0, 1, n), k) * zoom

    p = subprocess.Popen(
        ['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24',
         '-s', f'{w}x{h}', '-r', str(fps), '-i', '-', '-an',
         '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '22',
         '-pix_fmt', 'yuv420p', '-movflags', '+faststart', out],
        stdin=subprocess.PIPE)

    i = 0
    while True:
        if i > 0:
            ok, fr = cap.read()
            if not ok:
                break
        M = cv2.getRotationMatrix2D((w / 2.0, h / 2.0), float(rot[i % n]),
                                    float(1.0 + zm[i % n]))
        M[0, 2] += float(tx[i % n])
        M[1, 2] += float(ty[i % n])
        out_fr = cv2.warpAffine(fr, M, (w, h), borderMode=cv2.BORDER_REPLICATE)
        p.stdin.write(out_fr.tobytes())
        i += 1
    p.stdin.close()
    p.wait()
    cap.release()
    return out, i


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('out')
    ap.add_argument('--seed', type=int, default=0)
    ap.add_argument('--amp-px', type=float, default=4.0)
    ap.add_argument('--amp-deg', type=float, default=0.7)
    ap.add_argument('--zoom', type=float, default=0.01)
    a = ap.parse_args()
    print(*handheld(a.src, a.out, a.seed, a.amp_px, a.amp_deg, a.zoom))


if __name__ == '__main__':
    main()
