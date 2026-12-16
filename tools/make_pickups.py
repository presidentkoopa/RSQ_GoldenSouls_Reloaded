#!/usr/bin/env python3
"""make_pickups.py: the floor voxels of the pickups, each from ONE side-view sprite through tools/sprite_vox.py (three
passes: silhouette, thickness, rim shade and palette). Run by hand when a sprite or a size changes; what it writes
(meshes/pickups/<name>.kvx, <name>.skin.png, pickups.json) is committed and tools/build.py turns each KVX into the MD3
the MODELDEF hangs on the pickup's sprite frame.

    python3 tools/make_pickups.py <Golden Souls' unpacked folder>

The sprites are Golden Souls' own pickup pictures, read from its folder (never copied into this repo); the Revolver's is
drawn here from the set's revolver mesh, because Golden Souls' Revolver lies on the floor as Doom's pistol sprite.
Sizes are real ones (cm, the longest side of the picture)."""
import os, sys, re, json, subprocess
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(HERE, 'lib'))
FF = os.environ.get('RSQ_UBQ', '/home/claude/rsq_ubqseries') + '/FlashFlare/tools'
OUT = os.path.join(REPO, 'meshes', 'pickups')
# name: (sprite in Golden Souls' folder | 'mesh:<gun>', round, length cm, the actor it lies as, sprite, frame)
#   gun: the set's gun whose floor frame (F) wears it.  actor: Golden Souls' pickup class whose sprite frame wears it.
P = [
 ('revolver',   'mesh:revolver',                     0.7, 30.0, dict(gun='revolver')),
 ('overunder',  'sprites/ouwsa0.png',                0.7, 96.0, dict(gun='overunder')),
 ('ak47',       'sprites/ak4ia0.png',                0.7, 87.0, dict(gun='ak47')),
 ('autoshotgun', 'sprites/ashwa0.png',               0.7, 93.5, dict(gun='autoshotgun')),
 ('cannon',     'sprites/cnwda0.png',                1.0, 80.0, dict(gun='cannon')),
 ('spikegun',   'sprites/nagwa0.png',                0.7, 49.0, dict(gun='spikegun')),
 ('railbow',    'sprites/rbgwa0.png',                0.35, 105.0, dict(gun='railbow')),
 ('rev_ammo',   'sprites/weapons/revolver/CLAMA0.png', 1.0, 7.0, dict(actor='Rev_Ammo', spr='CLAM', fr='A')),
 ('shells',     'sprites/item/ammo/SHE2A0.png',      1.0, 9.0, dict(actor='ShotgunShells', spr='SHE2', fr='A')),
 ('shellbox',   'sprites/item/ammo/SBO2A0.png',      1.0, 13.0, dict(actor='ShotgunShellBox', spr='SBO2', fr='A')),
 ('ak_mag',     'sprites/weapons/ak47/AKAMA0.png',   0.8, 16.0, dict(actor='Ak_Mag', spr='AKAM', fr='A')),
 ('spikes',     'sprites/item/ammo/nagwb0.png',      1.0, 16.0, dict(actor='Spikeammo', spr='NAGW', fr='B')),
 ('rainbow',    'sprites/rblea0.png',                1.0, 16.0, dict(actor='RainbowAmmo', spr='RBLE', fr='A')),
 ('cannonball', 'sprites/item/ammo/CBAMB0.png',      1.0, 12.0, dict(actor='CannonballAmmo', spr='CBAM', fr='B')),
 ('cannonbox',  'sprites/item/ammo/CBAMA0.png',      1.0, 30.0, dict(actor='CannonballBox', spr='CBAM', fr='A')),
]

def mesh_sprite(gun, dst, px_per_cm=1.6):
    """a side picture of the set's own gun mesh, textured, the muzzle to the right"""
    import mesh, guns
    spec = guns.MESH[gun]; S = mesh.normalise(spec); A = mesh.pts(S); mn, mx = A.min(0), A.max(0)
    W = int((mx[0] - mn[0]) * px_per_cm) + 2; H = int((mx[2] - mn[2]) * px_per_cm) + 2
    col = np.zeros((H, W, 4), np.uint8); zb = np.full((H, W), -1e9)
    for s in S:
        tex = Image.open(os.path.join(os.path.dirname(spec['src']), s['shader'])).convert('RGB'); T = np.asarray(tex); th, tw = T.shape[:2]
        v = s['xyz']; X = (v[:, 0] - mn[0]) * px_per_cm + 1; Y = (mx[2] - v[:, 2]) * px_per_cm + 1; Z = -v[:, 1]		# seen from the right side
        for a, b, c in s['tris']:
            x0, x1 = int(min(X[a], X[b], X[c])), int(max(X[a], X[b], X[c])) + 1; y0, y1 = int(min(Y[a], Y[b], Y[c])), int(max(Y[a], Y[b], Y[c])) + 1
            d = (Y[b] - Y[c]) * (X[a] - X[c]) + (X[c] - X[b]) * (Y[a] - Y[c])
            if abs(d) < 1e-9: continue
            for py in range(max(0, y0), min(H, y1 + 1)):
                for qx in range(max(0, x0), min(W, x1 + 1)):
                    fx, fy = qx + 0.5, py + 0.5
                    l1 = ((Y[b] - Y[c]) * (fx - X[c]) + (X[c] - X[b]) * (fy - Y[c])) / d; l2 = ((Y[c] - Y[a]) * (fx - X[c]) + (X[a] - X[c]) * (fy - Y[c])) / d; l3 = 1 - l1 - l2
                    if l1 < -0.02 or l2 < -0.02 or l3 < -0.02: continue
                    z = l1 * Z[a] + l2 * Z[b] + l3 * Z[c]
                    if z <= zb[py, qx]: continue
                    uv = l1 * s['st'][a] + l2 * s['st'][b] + l3 * s['st'][c]
                    zb[py, qx] = z; col[py, qx, :3] = T[int(uv[1] % 1.0 * th) % th, int(uv[0] % 1.0 * tw) % tw]; col[py, qx, 3] = 255
    Image.fromarray(col, 'RGBA').save(dst)

def main():
    parent = sys.argv[1]; os.makedirs(OUT, exist_ok=True); rows = []
    for name, spr, rnd, cm, where in P:
        if spr.startswith('mesh:'):
            src = '/tmp/rsqgs_%s_side.png' % name; mesh_sprite(spr[5:], src)
        else: src = os.path.join(parent, spr)
        im = Image.open(src); wide = im.width >= im.height
        # sprite_vox scales by the picture's WIDTH: a tall picture's length is its height
        length_x = cm if wide else cm * im.getbbox()[2] / max(1, (im.getbbox()[3] - im.getbbox()[1]))
        kvx = os.path.join(OUT, name + '.kvx'); skin = os.path.join(OUT, name + '.skin.png')
        o = subprocess.run([sys.executable, '-I', os.path.join(HERE, 'sprite_vox.py'), FF, src, kvx, skin, '-', str(rnd), '%.2f' % length_x], capture_output=True, text=True)
        if o.returncode: sys.exit(o.stderr)
        m = re.search(r'(\d+) x (\d+) x (\d+) voxels.*scale ([\d.]+)', o.stdout); print(o.stdout.strip())
        rows.append(dict(name=name, size=[int(m.group(i)) for i in (1, 2, 3)], scale=float(m.group(4)), cm=cm, round=rnd, source=spr, **where))
    json.dump(rows, open(os.path.join(OUT, 'pickups.json'), 'w'), indent=1)
if __name__ == '__main__': main()
