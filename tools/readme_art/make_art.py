#!/usr/bin/env python3
"""make_art.py: the README's art, drawn here (nothing from the parent's pk3). From the repo root:
    python3 tools/readme_art/make_art.py
Writes docs/img/: title.gif and h2_*.gif (the series' lettering, arcade.py, Brutal Wolf VR's README kit), divider.png,
and armoury.png: every gun's cube look (Gun Look's default), side and three-quarter, rendered from meshes/cube by
cubeview.py, in two columns. Set-specific words: readme_art.json next to this file."""
import os, sys, json, subprocess
from PIL import Image, ImageDraw
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import arcade as A
ROOT = os.path.dirname(os.path.dirname(HERE)); OUT = os.path.join(ROOT, 'docs', 'img')
CFG = json.load(open(os.path.join(HERE, 'readme_art.json')))

def headings():
    for name, text in CFG['heads'].items():
        A.save_gif(A.rema_frames(text, CFG.get('head_ramp', 'lime'), cell=3), A.DURS, os.path.join(OUT, 'h2_%s.gif' % name))
    A.save_gif(A.rema_frames(CFG['title'], CFG.get('title_ramp', 'amber'), cell=4, stretch=False), A.DURS, os.path.join(OUT, 'title.gif'))

def divider():
    W = 900; im = Image.new('RGBA', (W, 10), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    lo, hi = tuple(CFG.get('rule_lo', (40, 30, 20))), tuple(CFG.get('rule_hi', (255, 170, 60)))
    for x in range(W):
        t = 1 - abs(x - W / 2) / (W / 2); d.line((x, 4, x, 5), fill=A.mix(lo, hi, t) + (int(255 * t),))
    im.save(os.path.join(OUT, 'divider.png'), optimize=True)

def armoury():
    files = [os.path.join(ROOT, 'meshes', 'cube', k + '.md3') for k in CFG['guns']]
    tmp = '/tmp/armoury_%s.png' % os.path.basename(ROOT)
    subprocess.check_call([sys.executable, os.path.join(HERE, 'cubeview.py'), tmp] + files, stdout=subprocess.DEVNULL)
    im = Image.open(tmp); w, h = im.size; a = np.array(im)
    rows = [y for y in range(h) if (a[y] == [30, 30, 36]).all()]
    cut = min(rows, key=lambda y: abs(y - h // 2)) if len(files) > 3 else h
    L = im.crop((0, 0, w, cut)); R = im.crop((0, cut, w, h)) if cut < h else None
    out = Image.new('RGB', (w * 2 + 10 if R else w, max(L.height, R.height if R else 0)), (30, 30, 36))
    out.paste(L, (0, 0))
    if R: out.paste(R, (w + 10, 0))
    out.save(os.path.join(OUT, 'armoury.png'))

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); headings(); divider(); armoury()
    for f in sorted(os.listdir(OUT)): print(f, os.path.getsize(os.path.join(OUT, f)))
