#!/usr/bin/env python3
"""cube_guns.py: the Golden Souls guns as cube models. The real-world guns (AK47, Over and Under, Auto Shotgun, Revolver;
obj=True) are our own model of the gun sampled into 2 mm cubes in Golden Souls' colours for it (tools/lib/meshcube.py,
owner 2026-12-16); the rest are made from the game's own pickup sprites with Voxel CubeKit's
forge_sprite (the sprite-to-cube-model skill), written as MD3s in meshes/cube/ for the cube look (build.py --look cube).

Each row: the pickup sprite, part rectangles painted over it (sprite pixels, x0 x1 y0 y1 inclusive, y down), the depth
of each part (round: 1.0 round, about 0.55 flat), pixels painted in where the sprite shows nothing to load (the Auto
Shotgun's magazine), and pieces built from CubeKit shapes (shells, the RailBow's scope). The Revolver has no pickup sprite
of its own in Golden Souls 1: it is the cube study forge/gs1_revolver.py.
    python3 tools/cube_guns.py            (needs presidentkoopa/blender-cubekit next to this repo, and Pillow)
Writes meshes/cube/<gun>.md3 + <gun>_cube.png (a palette, 4 x 4 texels a colour) + cube_parts.json (part -> surface)."""
import os, sys, json, math
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.dirname(HERE)
CK = os.environ.get('CUBEKIT', os.path.join(os.path.dirname(REPO), 'blender-cubekit'))
sys.path[:0] = [CK, os.path.join(REPO, 'forge'), '/home/claude/presidentkoopa/rsq_brutaldoom_reloaded/tools/rsm_nades']
import forge, forge_sprite, md3io
sys.path.insert(0, os.path.join(HERE, 'lib')); import meshcube
forge.NOISE = 0.0		# no per-cube colour noise: flat faces of one colour join, so far fewer faces and colours
SPR = os.environ.get('GS1_SPRITES', '/mnt/user-data/uploads/GOLDENSOULS/00_SMD2_A1_GoldenSouls1_Full_1.4/sprites')
OUT = os.path.join(REPO, 'meshes', 'cube')
COLOURS = None		# every colour of the sprite: maximum detail (owner, 2026-12-16)
TIMES = 4		# Scale2x passes: each sprite pixel is 16 quarter cubes across (4 main cubes)
K = 2 ** (TIMES - 2)	# main cubes per sprite pixel

GUNS = {
 'ak47':        dict(obj=True, q=0.0005, sprite='ak4ia0.png', round=0.55, parts={'mag': (26, 35, 6, 15), 'bolt': (31, 34, 2, 3)}, rounds={'mag': 0.5}, grip=(20.5, 9.0)),
 'overunder':   dict(obj=True, sprite='ouwsa0.png', round=0.5, parts={'barrels': (38, 71, 1, 6)}, rounds={'barrels': 0.9}, grip=(21.0, 7.5), shells=True),
 'autoshotgun': dict(obj=True, paint=True, sprite='ashwa0.png', round=0.55, parts={'mag': (25, 30, 5, 10), 'bolt': (27, 30, 2, 3)}, rounds={'mag': 0.6}, grip=(21.5, 6.5),
                     paint_px=[((25, 30, 5, 10), (54, 54, 60)), ((25, 30, 10, 10), (34, 34, 38))]),
 'cannon':      dict(sprite='cnwda0.png', round=1.0, parts={}, grip=(17.5, 12.5), ball=True),	# a bore at the muzzle and the ball loaded in it
 'spikegun':    dict(sprite='nagwa0.png', round=0.55, parts={'mag': (26, 33, 9, 11), 'bolt': (18, 22, 0, 0)}, rounds={'mag': 0.5}, grip=(5.5, 9.0)),	# the spike strip under it; the bump on top racks
 'railbow':     dict(sprite='rbgwa0.png', round=0.55, parts={}, grip=(12.5, 8.0), scope=True),
}

def shade(c, k): return tuple(int(max(0, min(255, v * k))) for v in c)

def painted_sprite(key, g):
    """The pickup sprite with the art it does not show painted in (the Auto Shotgun's magazine), saved for the cube makers."""
    im = Image.open(os.path.join(SPR, g['sprite'])).convert('RGBA')
    for (x0, x1, y0, y1), col in g.get('paint_px', []):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                k = 1.15 - 0.3 * (y - y0) / max(1, y1 - y0)
                im.putpixel((x, y), shade(col, k) + (255,))
    path = '/tmp/cube_%s_painted.png' % key; im.save(path)
    return path

def sprite_model(key, g):
    im = Image.open(os.path.join(SPR, g['sprite'])).convert('RGBA'); w, h = im.size
    for (x0, x1, y0, y1), col in g.get('paint_px', []):		# art the sprite does not show
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                k = 1.15 - 0.3 * (y - y0) / max(1, y1 - y0)
                im.putpixel((x, y), shade(col, k) + (255,))
    mask = Image.new('RGB', (w, h), (0, 0, 0)); cols = {}
    for i, (name, (x0, x1, y0, y1)) in enumerate(g['parts'].items()):
        c = (40 + 50 * i, 200 - 40 * i, 90); cols[c] = name
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if im.getpixel((x, y))[3] >= 128: mask.putpixel((x, y), c)
    tmp = '/tmp/cube_%s' % key; im.save(tmp + '.png'); mask.save(tmp + '_mask.png')
    rnd = dict(g.get('rounds', {})); rnd['body'] = g['round']
    m = forge_sprite.model(tmp + '.png', 'gs1_' + key, round=rnd, times=TIMES, colours=COLOURS, dither=False, part_mask=tmp + '_mask.png', parts=cols)
    # sprite pixel -> model units: x = px, z = h - py, K main cubes a sprite pixel
    m.gs_px = lambda px, py, h=h: (px * K, 0.0, (h - py) * K)
    if g.get('shells'):		# two shells at the breech (loaded) and one to hold: red hull, brass head
        bx = g['parts']['barrels'][0]; y0, y1 = g['parts']['barrels'][2:]
        for part, (cy, cz) in (('shells', (0.0, h - (y0 + 1.5))), ('shells', (0.0, h - (y1 - 1.0))), ('shell', (6.0, h - 3.0))):
            m.part = part
            m.cyl((bx - 0.5) * K, (bx + 3.5) * K, cy * K, cz * K, 0.75 * K, (190, 40, 36), size=0.25, edge=0.25)
            m.cyl((bx - 0.5) * K, (bx + 0.5) * K, cy * K, cz * K, 0.8 * K, (214, 168, 70), size=0.25, edge=0.25)
    if g.get('ball'):		# the Cannon (owner's charter: it loads by hand): a bore cut into the muzzle, the ball in it
        # the ball 7 cm across on an 80 cm cannon 44 pixels long: 1.9 pixels; the bore on the barrel's middle row
        bx = float(w); bz = (h - 6.5) * K; r = 1.9 * K
        m.part = 'body'
        m.cyl((bx - 4.0) * K, (bx + 0.5) * K, 0.0, bz, r + 0.3 * K, (20, 20, 20), size=0.25, edge=0.25, carve=True)
        m.part = 'ball'
        m.ball((bx - 2.6) * K, 0.0, bz, r, (44, 44, 44), size=0.25, edge=0.25)		# CBAMA0's middle grey
    if g.get('scope'):		# a scope on the rail, and its glass (the picture shows here while the scope is on)
        m.part = 'scope'
        m.cyl(17.0 * K, 27.0 * K, 0.0, (h + 1.5) * K, 1.2 * K, (44, 46, 52), size=0.25, edge=0.25)
        m.part = 'glass'
        m.cyl(16.75 * K, 17.0 * K, 0.0, (h + 1.5) * K, 1.0 * K, (120, 200, 255), size=0.25, edge=0.25)
    return m

def revolver_model():
    import gs1_revolver
    m = gs1_revolver.build()
    for cell in list(m.full): m.full[cell][2] = merge_revolver(m.full[cell][2])
    for sub in m.fine.values():
        for v in sub.values(): v[2] = merge_revolver(v[2])
    # every colour kept (maximum detail); full one-colour blocks still join into whole cubes
    forge_sprite.join_blocks(m)
    return m

def merge_revolver(p):
    if p.startswith('round'): return 'rounds'
    if p in ('cylinder', 'ejector_rod'): return 'cylinder'
    return 'body'

def enc(n):
    x, y, z = n
    lat = int(round(math.atan2(y, x) * 255 / (2 * math.pi))) & 255 if (abs(x) > 1e-6 or abs(y) > 1e-6) else 0
    lng = int(round(math.acos(max(-1, min(1, z))) * 255 / (2 * math.pi))) & 255
    return np.int16(np.uint16((lng << 8) | lat).view(np.int16))

def write(key, m):
    F = m.faces(); parts = sorted(set(f[0] for f in F), key=lambda p: (p != 'body', p))
    pal = sorted(set(tuple(int(c) for c in f[3]) for f in F)); idx = {c: i for i, c in enumerate(pal)}
    per = 64; W = per * 4; H = 4 * ((len(pal) + per - 1) // per); tex = Image.new('RGB', (W, max(4, H)))
    for c, i in idx.items():
        for dy in range(4):
            for dx in range(4): tex.putpixel(((i % per) * 4 + dx, (i // per) * 4 + dy), c)
    skin = '%s_cube.png' % key; tex.save(os.path.join(OUT, skin)); H = max(4, H)
    surfs = []; table = {}
    for si, p in enumerate(parts):
        xyz = []; st = []; nrm = []; tris = []
        for part, corners, d, rgb in F:
            if part != p: continue
            i = idx[tuple(int(c) for c in rgb)]; u = ((i % per) * 4 + 2) / W; v = ((i // per) * 4 + 2) / H
            b = len(xyz)
            for c in corners: xyz.append(c); st.append((u, v)); nrm.append(enc(d))
            # quad winding: keep the face pointing along d
            a0, a1, a2 = (np.array(corners[k]) for k in (0, 1, 2))
            if np.dot(np.cross(a1 - a0, a2 - a0), d) > 0: tris += [(b, b + 2, b + 1), (b, b + 3, b + 2)]
            else: tris += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
        surfs.append(dict(name=p.encode(), tris=np.array(tris), st=np.array(st), xyz=np.array(xyz, float), nrm=np.array(nrm, dtype='<i2'), shader=skin.encode()))
        table[p] = si
    md3io.write(os.path.join(OUT, key + '.md3'), key.encode(), surfs)
    print('cube %-11s parts %-34s faces %5d  colours %3d' % (key, ' '.join('%s:%d' % kv for kv in table.items()), len(F), len(pal)))
    return table

def main():
    os.makedirs(OUT, exist_ok=True); info = {}
    only = [k for k in os.environ.get('ONLY', '').split(',') if k]		# ONLY=cannon,spikegun: remake just these
    if only: info = json.load(open(os.path.join(OUT, 'cube_parts.json')))
    for key, g in GUNS.items():
        if only and key not in only: continue
        if g.get('obj'):	# a real-world gun (owner): our model's shape, Golden Souls' sprite colours for it
            src = os.path.join(SPR, g['sprite'])
            if g.get('paint'):		# the model's texture is one colour all over: colour from the sprite, shaded by the texture
                m = meshcube.model(forge, forge_sprite.join_blocks, os.path.join(REPO, 'out', 'tree', 'models', 'rsqgs', key), key, paint=meshcube.SpritePaint(painted_sprite(key, g)))
            else:
                m = meshcube.model(forge, forge_sprite.join_blocks, os.path.join(REPO, 'out', 'tree', 'models', 'rsqgs', key), key, meshcube.Palette(meshcube.sprite_colours(src)), q=g.get('q', meshcube.Q))
            m.gs_px = lambda a, b: (0.0, 0.0, 0.0); g['grip'] = (0, 0)	# the grip is the model's origin
        else:
            m = sprite_model(key, g)
        t = write(key, m)
        pts = np.array([c for f in m.faces() for c in f[1]]); lo, hi = pts.min(0), pts.max(0)
        gx, gy, gz = m.gs_px(*g['grip'])
        info[key] = dict(parts=t, grip_frac=((gx - lo[0]) / (hi[0] - lo[0]), (gz - lo[2]) / (hi[0] - lo[0])))
    if only and 'revolver' not in only:
        json.dump(info, open(os.path.join(OUT, 'cube_parts.json'), 'w'), indent=1); return
    # the Revolver is a real-world gun with no Golden Souls sprite: our model's shape in the colours of the revolver study
    study = revolver_model()
    cols = [tuple(int(c) for c in v[0]) for v in list(study.full.values()) + [w for sub in study.fine.values() for w in sub.values()]]
    m = meshcube.model(forge, forge_sprite.join_blocks, os.path.join(REPO, 'out', 'tree', 'models', 'rsqgs', 'revolver'), 'revolver', meshcube.Palette(cols))
    t = write('revolver', m)
    info['revolver'] = dict(parts=t)
    json.dump(info, open(os.path.join(OUT, 'cube_parts.json'), 'w'), indent=1)

if __name__ == '__main__': main()
