"""Read the Persona pose prompt from a 720x1280 Persona SDK screenshot.

The Persona SDK renders the pose prompt as a large heading at y≈700-760.
We classify it by nearest-template match (no OCR needed, no text nodes exist
in uiautomator because the SDK renders on a SurfaceView/canvas).

Usage:
    python prompt_reader.py shot.png                 # prints label + score
    python prompt_reader.py --make-templates shots/  # build templates.json

Templates are stored next to this file in prompt_templates/ as 90x20 gray
PNGs named <label>.png.  Labels: look_left, look_right, tilt_down, tilt_up,
center, closer, sweep, unknown.
"""
import argparse
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TPL_DIR = os.path.join(HERE, 'prompt_templates')
CROP = (0, 640, 720, 800)
SIZE = (90, 20)
THRESH = 0.065
# look_left vs look_right differ only by one word (~x 348-455, y 705-751);
# the 90x20 coarse feature cannot tell them apart -> separate hi-res word match.
WORD_CROP = (348, 705, 455, 751)
WORD_SIZE = (107, 46)


def feat(img):
    g = img.convert('L').crop(CROP).resize(SIZE)
    return list(g.getdata())


def load_templates():
    out = {}
    if not os.path.isdir(TPL_DIR):
        return out
    for f in os.listdir(TPL_DIR):
        if f.endswith('.png') and not f.startswith(('word_', 'toast_')):
            out[f[:-4]] = feat(Image.open(os.path.join(TPL_DIR, f)))
    return out


def wordfeat(img):
    g = img.convert('L').crop(WORD_CROP).resize(WORD_SIZE)
    return list(g.getdata())


WORD_LABEL = {'word_left': 'look_left', 'word_right': 'look_right',
              'word_up': 'tilt_up', 'word_down': 'tilt_down'}


def load_word_templates():
    out = {}
    for k, lbl in WORD_LABEL.items():
        p = os.path.join(TPL_DIR, k + '.png')
        if os.path.isfile(p):
            out[lbl] = wordfeat(Image.open(p))
    return out


def classify(img, templates=None):
    templates = templates if templates is not None else load_templates()
    v = feat(img)
    best, best_s = None, 1e9
    for k, t in templates.items():
        s = sum(abs(a - b) for a, b in zip(v, t)) / (len(v) * 255.0)
        if s < best_s:
            best, best_s = k, s
    if best is None or best_s > THRESH:
        return 'unknown', best_s
    if best in ('look_left', 'look_right', 'tilt_up', 'tilt_down'):
        # the coarse 90x20 crop separates the pose families, but up/down and
        # left/right differ by one word only -> hi-res word match decides
        pair = ('look_left', 'look_right') if best.startswith('look_') else ('tilt_up', 'tilt_down')
        wt = {k: v for k, v in load_word_templates().items() if k in pair}
        if len(wt) == 2:
            w = wordfeat(img)
            best = min(wt, key=lambda k: sum(abs(a - b) for a, b in zip(w, wt[k])))
            best_s = 0.0
    return best, best_s


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('shot', nargs='?')
    ap.add_argument('--make-templates', metavar='OUTDIR')
    a = ap.parse_args()
    if a.make_templates:
        os.makedirs(TPL_DIR, exist_ok=True)
        for n in ('look_left', 'tilt_down', 'center'):
            pass
        print('use scripts/make_templates.py')
        return
    if not a.shot:
        ap.print_help()
        sys.exit(2)
    lab, s = classify(Image.open(a.shot))
    print(f'{lab} {s:.4f}')


if __name__ == '__main__':
    main()
