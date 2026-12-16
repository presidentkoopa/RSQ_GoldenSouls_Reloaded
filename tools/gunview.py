"""gunview.py: a side and top picture of a gun's normalised mesh with a 5 cm grid, one colour a surface (or a part), to
pick the grip point and check the parts.  usage: python3 tools/gunview.py <gun> <out.png> [parts]"""
import sys, os, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lib'))
import mesh, guns
from PIL import Image, ImageDraw
COLS = [(230,80,80),(80,200,120),(90,140,240),(240,200,70),(200,110,230),(90,220,220),(250,150,60),(190,190,190),(150,100,70),(120,240,60),(255,120,180),(110,110,255)]
def draw(name, out, grip=None):
    spec = guns.MESH[name]; S = mesh.normalise(spec); P = mesh.pts(S); mn, mx = P.min(0), P.max(0)
    px = min(14.0, 1500 / (mx[0] - mn[0] + 10)); W = int((mx[0] - mn[0] + 10) * px); Hs = int((mx[2] - mn[2] + 10) * px); Ht = int((mx[1] - mn[1] + 10) * px)
    im = Image.new('RGB', (W, Hs + Ht + 14 * len(S)), (58, 60, 72)); d = ImageDraw.Draw(im)
    X = lambda x: (x - mn[0] + 5) * px; Z = lambda z: Hs - (z - mn[2] + 5) * px; Y = lambda y: Hs + (mx[1] - y + 5) * px
    for g in range(-10, 130, 5):
        d.line((X(g), 0, X(g), Hs + Ht), fill=(84, 86, 100)); d.text((X(g) + 2, 2), str(g), fill=(150, 150, 160))
        if Z(g) > 0: d.line((0, Z(g), W, Z(g)), fill=(84, 86, 100)); d.text((2, Z(g) - 10), str(g), fill=(150, 150, 160))
    L = np.array([0.3, 0.5, 0.8]); L /= np.linalg.norm(L)
    for view in (0, 1):
        polys = []
        for i, s in enumerate(S):
            v = s['xyz']; a, b, c = v[s['tris'][:, 0]], v[s['tris'][:, 1]], v[s['tris'][:, 2]]
            n = np.cross(b - a, c - a); n /= (np.linalg.norm(n, axis=1)[:, None] + 1e-12); sh = np.abs(n @ L) * 0.6 + 0.4
            z = (a + b + c)[:, 1] / 3 if view == 0 else (a + b + c)[:, 2] / 3
            col = COLS[i % len(COLS)]
            for k in range(len(a)):
                pp = [(X(p[0]), Z(p[2])) if view == 0 else (X(p[0]), Y(p[1])) for p in (a[k], b[k], c[k])]
                polys.append((z[k], pp, tuple(int(x * sh[k]) for x in col)))
        polys.sort(key=lambda t: t[0])
        for z, pp, col in polys: d.polygon(pp, fill=col)
    for i, s in enumerate(S): d.text((6, Hs + Ht + 14 * i), '%d %s' % (s['index'], s['name']), fill=COLS[i % len(COLS)])
    g = grip or spec.get('grip')
    if g: d.ellipse((X(g[0]) - 6, Z(g[2]) - 6, X(g[0]) + 6, Z(g[2]) + 6), outline=(255, 255, 0), width=2)
    im.save(out)
if __name__ == '__main__': draw(sys.argv[1], sys.argv[2])
