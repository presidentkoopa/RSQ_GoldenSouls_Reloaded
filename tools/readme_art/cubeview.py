# cubeview.py: side and three-quarter renders of cube MD3s (each face its palette colour), one row per gun.
#   python3 cubeview.py out.png a.md3 [b.md3 ...]   (each md3 with its <name>_cube.png palette beside it)
import os, sys, numpy as np
sys.path.insert(0, os.environ.get('MD3IO', '/home/claude/presidentkoopa/rsq_brutaldoom_reloaded/tools/rsm_nades'))
import md3io
from PIL import Image, ImageDraw
out, files = sys.argv[1], sys.argv[2:]
rows = []
for f in files:
    m = md3io.read(f); skin = Image.open(f[:-4] + '_cube.png').convert('RGB'); W, H = skin.size
    tris = []
    for s in m['surfs']:
        v = s['xyz'][0]; st = s['st']
        for t in s['tris']:
            u, w = st[t[0]]; tris.append((v[list(t)], skin.getpixel((min(W - 1, int(u * W)), min(H - 1, int(w * H))))))
    views = []
    for yaw, pitch in ((0, 0), (35, 20)):
        a, b = np.radians(yaw), np.radians(pitch)
        R = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
        P = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]]) @ R
        pts = [(P @ p.T).T for p, _ in tris]
        allp = np.concatenate(pts); lo, hi = allp.min(0), allp.max(0)
        S = 760 / (hi[0] - lo[0]); Hh = int((hi[2] - lo[2]) * S) + 20
        im = Image.new('RGB', (780, Hh), (58, 60, 68)); d = ImageDraw.Draw(im)
        L = np.array([0.3, -0.6, 0.75]); L /= np.linalg.norm(L)
        order = np.argsort([q[:, 1].mean() for q in pts])[::-1]
        for i in order:
            q = pts[i]; n = np.cross(q[1] - q[0], q[2] - q[0]); ln = np.linalg.norm(n) or 1
            sh = 0.55 + 0.45 * abs(n @ L) / ln
            d.polygon([(10 + (x - lo[0]) * S, Hh - 10 - (z - lo[2]) * S) for x, y, z in q], fill=tuple(int(c * sh) for c in tris[i][1]))
        views.append(im)
    rows += views
Wt = max(r.width for r in rows); Ht = sum(r.height for r in rows) + 6 * len(rows)
sheet = Image.new('RGB', (Wt, Ht), (30, 30, 36)); y = 0
for r in rows: sheet.paste(r, (0, y)); y += r.height + 6
sheet.save(out); print(out, sheet.size)
