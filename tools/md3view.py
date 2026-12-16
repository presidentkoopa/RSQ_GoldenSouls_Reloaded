# Side and top pictures of an MD3, one colour per surface, to check parts and which way it points.
import sys, numpy as np
sys.path.insert(0, '/home/claude/presidentkoopa/rsq_brutaldoom_reloaded/tools/rsm_nades')
import md3io
from PIL import Image, ImageDraw
m = md3io.read(sys.argv[1]); W = 900
pts = np.concatenate([s['xyz'][0] for s in m['surfs']]); mn, mx = pts.min(0), pts.max(0); k = (W - 40) / (mx[0] - mn[0])
Hs = int((mx[2] - mn[2]) * k) + 40; Ht = int((mx[1] - mn[1]) * k) + 40
im = Image.new('RGB', (W, Hs + Ht), (60, 62, 70)); d = ImageDraw.Draw(im)
cols = [(230,80,80),(80,200,120),(90,140,240),(240,200,70),(200,110,230),(90,220,220),(250,150,60),(180,180,180),(140,90,60),(120,240,60),(255,120,180),(100,100,255)]
for i, s in enumerate(m['surfs']):
    v = s['xyz'][0]; c = cols[i % len(cols)]
    for t in s['tris']:
        d.polygon([(20 + (v[a][0] - mn[0]) * k, Hs - 20 - (v[a][2] - mn[2]) * k) for a in t], outline=c)
        d.polygon([(20 + (v[a][0] - mn[0]) * k, Hs + 20 + (mx[1] - v[a][1]) * k) for a in t], outline=c)
    d.text((6, 4 + 11 * i), s['name'].split(b'\0')[0].decode(), fill=c)
im.save(sys.argv[2])
