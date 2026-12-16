#!/usr/bin/env python3
"""A floor-pickup voxel from one side-view sprite, in three passes.

  pass 1  silhouette: one voxel per opaque pixel, the sprite's own colours.
  pass 2  body: every pixel gets a thickness from how deep inside the shape it sits (distance to the nearest edge),
          so a barrel comes out thin and round, a stock or a box thick, and edges taper instead of ending in a wall.
          ROUND (0..1) sets how thick: 0.7 suits guns (flatter than tall), 1.0 a ball, a can or a cannon barrel.
  pass 3  finish: specks removed, the rim (the faces seen from above and below) shaded a step darker so the outline
          reads, then the colours cut to the 254 a KVX can hold.

    python3 -I tools/sprite_vox.py <kvx tools dir> <sprite.png> <out.kvx> <skin.png> [preview.png] [round] [length_cm]
Prints the voxel size and, when length_cm is given, the MODELDEF scale that makes it that long in the world
(1 map unit taken as 2.54 cm, the series' rule for pickups).
"""
import sys
from PIL import Image
sys.path.insert(0, sys.argv[1])
from kvx import Kvx

ROUND = float(sys.argv[6]) if len(sys.argv) > 6 else 0.7
RIM_SHADE = 0.78


def passes(sprite):
    im = Image.open(sprite).convert('RGBA')
    w, h = im.size
    px = im.load()
    # ---- pass 1: silhouette
    solid = {(x, y) for x in range(w) for y in range(h) if px[x, y][3] >= 128}
    # pass 3 (part): single stray pixels with no neighbour go
    solid = {p for p in solid if any((p[0] + dx, p[1] + dy) in solid for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy)}
    xs = [p[0] for p in solid]; ys = [p[1] for p in solid]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    W, H = x1 - x0 + 1, y1 - y0 + 1
    # ---- pass 2: distance to the edge (4-neighbour steps), then thickness
    dist = {}
    frontier = [p for p in solid if any((p[0] + dx, p[1] + dy) not in solid for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    for p in frontier:
        dist[p] = 1
    while frontier:
        nxt = []
        for (x, y) in frontier:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (x + dx, y + dy)
                if q in solid and q not in dist:
                    dist[q] = dist[(x, y)] + 1
                    nxt.append(q)
        frontier = nxt
    thick = {p: max(1, int(round((2 * d - 1) * ROUND))) for p, d in dist.items()}
    D = max(thick.values())
    vox = {}
    for (x, y), t in thick.items():
        lo = (D - t) // 2
        r, g, b = px[x, y][:3]
        for yy in range(lo, lo + t):
            # ---- pass 3: a voxel with open air beside it in depth, on a thinner neighbour's side, is rim
            rim = (yy == lo or yy == lo + t - 1) and t > 1 and dist[(x, y)] == 1
            k = RIM_SHADE if rim else 1.0
            vox[(x - x0, yy, y - y0)] = (int(r * k), int(g * k), int(b * k))
    keys = list(vox)
    strip = Image.new('RGB', (len(keys), 1)); strip.putdata([vox[k] for k in keys])
    q = strip.quantize(colors=254, method=Image.Quantize.MEDIANCUT)
    qpal = (q.getpalette() or [])[:254 * 3]; qpal += [0] * (254 * 3 - len(qpal))
    idx = list(q.getdata())
    k = Kvx(); k.size = (W, D, H)
    for i, key in enumerate(keys):
        k.vox[key] = idx[i]
    k.pal = [(qpal[i * 3] >> 2, qpal[i * 3 + 1] >> 2, qpal[i * 3 + 2] >> 2) for i in range(254)] + [(0, 0, 0)] * 2
    k.pivot = (W / 2.0, D / 2.0, float(H))
    return k


if __name__ == '__main__':
    k = passes(sys.argv[2]); k.write(sys.argv[3])
    sk = Image.new('RGB', (16, 16)); sk.putdata([tuple((c << 2) | (c >> 4) for c in rgb) for rgb in k.pal]); sk.save(sys.argv[4])
    msg = '%s: %d x %d x %d voxels, %d filled' % (sys.argv[3].split('/')[-1], k.size[0], k.size[1], k.size[2], len(k.vox))
    if len(sys.argv) > 7:
        cm = float(sys.argv[7]); msg += ', %.0f cm long -> scale %.3f, %.1f cm thick' % (cm, cm / 2.54 / k.size[0], cm / k.size[0] * k.size[1])
    print(msg)
    if len(sys.argv) > 5 and sys.argv[5] != '-':
        from voxrender import render
        shots = [render(Kvx.read(sys.argv[3]), yaw=yw, elev=el, scale=5)[0] for yw, el in ((0, 0), (35, 25), (90, 10), (20, 70))]
        out = Image.new('RGBA', (sum(s.width + 8 for s in shots), max(s.height for s in shots)), (90, 90, 120, 255)); xx = 0
        for s in shots:
            out.alpha_composite(s, (xx, 0)); xx += s.width + 8
        out.save(sys.argv[5])
