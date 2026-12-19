"""Per-account video variant generator for the face-lock liveness feed.

Why: the same clip submitted from thousands of accounts is a fingerprint that
can (a) get the clip hash blocklisted and (b) link accounts together.  Every
account should get a slightly different file: different pixels, different
encode, different timing, sometimes mirrored.

Usage:
    python video_variants.py SOURCE OUT [--seed N] [--profile quick|full]
    python video_variants.py --pool DIR --count 50 --outdir variants

Transforms are cheap ffmpeg filters, all seeded by `seed` (deterministic):
  - horizontal mirror (50%)
  - speed 0.96..1.04 (setpts), then re-timed back to 25 fps
  - zoom-crop 0..6% (keep centre, scale to 1280x720)
  - brightness -0.05..+0.05, contrast 0.96..1.04, saturation 0.94..1.06
  - light noise (temporal) + tiny hue shift
  - re-encode: x264 CRF 20..26, preset veryfast, GOP 25..75, no audio, no metadata
  - container-level: -map_metadata -1, no rotation tag
"""
import argparse
import os
import random
import subprocess
import sys


def build_filter(rng, w=1280, h=720, prof='full'):
    f = []
    if rng.random() < 0.5:
        f.append('hflip')
    zoom = rng.uniform(1.0, 1.06)
    if zoom > 1.001:
        f.append(f'scale={int(w * zoom)}:{int(h * zoom)}')
        f.append(f'crop={w}:{h}')
    else:
        f.append(f'scale={w}:{h}')
    f.append('fps=25')
    if prof == 'full':
        b = rng.uniform(-0.05, 0.05)
        c = rng.uniform(0.96, 1.04)
        s = rng.uniform(0.94, 1.06)
        f.append(f'eq=brightness={b:.3f}:contrast={c:.3f}:saturation={s:.3f}')
        f.append(f'hue=h={rng.uniform(-3, 3):.2f}')
        f.append(f'noise=alls={rng.randint(2, 6)}:allf=t')
    return ','.join(f)


def make_variant(src, out, seed=0, prof='full'):
    rng = random.Random(seed)
    speed = rng.uniform(0.96, 1.04) if prof == 'full' else 1.0
    vf = build_filter(rng, prof=prof)
    if abs(speed - 1.0) > 1e-4:
        vf = f'setpts={speed:.4f}*PTS,' + vf
    crf = rng.randint(20, 26)
    gop = rng.randint(25, 75)
    cmd = ['ffmpeg', '-y', '-v', 'error', '-i', src, '-an', '-sn',
           '-vf', vf, '-c:v', 'libx264', '-preset', 'veryfast', '-crf', str(crf),
           '-g', str(gop), '-pix_fmt', 'yuv420p', '-map_metadata', '-1',
           '-metadata:s:v', 'rotate=0', out]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        raise SystemExit('ffmpeg failed: ' + r.stderr[-400:])
    dur = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
                          '-of', 'csv=p=0', out], capture_output=True, text=True).stdout.strip()
    return out, dur


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src', nargs='?')
    ap.add_argument('out', nargs='?')
    ap.add_argument('--seed', type=int, default=None)
    ap.add_argument('--profile', choices=['quick', 'full'], default='full')
    ap.add_argument('--pool', help='directory of source clips; generates variants')
    ap.add_argument('--count', type=int, default=1)
    ap.add_argument('--outdir', default='variants')
    a = ap.parse_args()
    if a.pool:
        srcs = [os.path.join(a.pool, f) for f in sorted(os.listdir(a.pool)) if f.endswith('.mp4')]
        os.makedirs(a.outdir, exist_ok=True)
        for i in range(a.count):
            src = srcs[i % len(srcs)]
            seed = a.seed + i if a.seed is not None else random.randrange(1 << 30)
            out = os.path.join(a.outdir, f'v{i:03d}_{os.path.splitext(os.path.basename(src))[0]}.mp4')
            print(*make_variant(src, out, seed, a.profile))
        return
    if not a.src or not a.out:
        ap.print_help()
        sys.exit(2)
    seed = a.seed if a.seed is not None else random.randrange(1 << 30)
    print(*make_variant(a.src, a.out, seed, a.profile))


if __name__ == '__main__':
    main()
