#!/usr/bin/env python3
"""make_cannonball.py: the Cannon's ball, so the Cannon loads by hand at the muzzle (2026-12-17, the owner's charter:
every gun animated, every VR mechanic, Golden Souls' own sound and damage). Writes meshes/cannon/cannon_rig.md3: the
Cannon mesh as it is (surface 0) and a cannonball (surface 1) sitting just inside the muzzle, where it shows while the
Cannon is loaded; the same ball is the one the off hand carries. Its texture, cannonball.png, is shaded in the greys of
Golden Souls' own cannonball sprite (CBAMA0), written here as numbers, not copied from the game.
    python3 tools/make_cannonball.py"""
import os, sys, math
import numpy as np
from PIL import Image
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, '/home/claude/presidentkoopa/rsq_brutaldoom_reloaded/tools/rsm_nades')
import md3io

GREYS = [14, 24, 29, 34, 39, 44, 49, 53, 58, 63, 95]		# CBAMA0's own greys, darkest to the highlight
BALL_CM = 7.0		# the ball's diameter: a hand closes round it (the Cannon's muzzle is 17 cm across outside)
CM_PER_UNIT = 80.0 / 101.5		# guns.py: the Cannon is 80 cm, William Riel's mesh 101.5 units


def enc(n):
    x, y, z = n
    lat = int(round(math.atan2(y, x) * 255 / (2 * math.pi))) & 255 if (abs(x) > 1e-6 or abs(y) > 1e-6) else 0
    lng = int(round(math.acos(max(-1, min(1, z))) * 255 / (2 * math.pi))) & 255
    return np.int16(np.uint16((lng << 8) | lat).view(np.int16))


def texture(path):
    """a 32 x 32 shading strip: u around the ball, v from the top (lit) to the bottom (shadow)"""
    W = H = 32; im = Image.new('RGB', (W, H))
    for y in range(H):
        for x in range(W):
            lit = 1.0 - y / (H - 1)					# light from above
            # a faint grain round the ball, from the sprite's own speckle
            k = lit * 0.85 + 0.15 * (((x * 7 + y * 3) % 5) / 4.0)
            g = GREYS[min(len(GREYS) - 2, int(k * (len(GREYS) - 1)))]	# the white highlight only as a dot, below
            im.putpixel((x, y), (g, g, g))
    for (x, y) in ((10, 4), (11, 4), (10, 5)): im.putpixel((x, y), (GREYS[-1],) * 3)
    im.save(path)


def main():
    src = os.path.join(REPO, 'meshes', 'cannon', 'cannon.md3')
    m = md3io.read(src); body = m['surfs'][0]
    X = np.asarray(body['xyz'][0], float)
    r = BALL_CM / 2 / CM_PER_UNIT
    tip = X[:, 0].max()
    c = np.array([tip - r - 1.5, 0.0, 0.0])		# just inside the muzzle, on the bore
    NU, NV = 16, 10; V = []; ST = []; N = []
    for j in range(NV + 1):
        v = j / NV; th = math.pi * v
        for i in range(NU + 1):
            u = i / NU; ph = 2 * math.pi * u
            n = np.array([math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th)])
            V.append(c + r * n); ST.append((u, v)); N.append(enc(n))
    T = []
    for j in range(NV):
        for i in range(NU):
            a = j * (NU + 1) + i; b = a + NU + 1
            T += [(a, a + 1, b), (a + 1, b + 1, b)]
    surfs = [dict(name=b'cannon', tris=np.asarray(body['tris']), st=np.asarray(body['st']), xyz=X,
                  nrm=np.asarray(body['nrm'][0]).astype('<i2'), shader=body['shaders'][0].rstrip(b'\0') or b'cannon.png'),
             dict(name=b'ball', tris=np.array(T), st=np.array(ST), xyz=np.array(V), nrm=np.array(N, dtype='<i2'), shader=b'cannonball.png')]
    out = os.path.join(REPO, 'meshes', 'cannon', 'cannon_rig.md3')
    md3io.write(out, b'cannon', surfs)
    texture(os.path.join(REPO, 'meshes', 'cannon', 'cannonball.png'))
    print('cannon_rig.md3: the Cannon and a %.1f cm ball %.1f units inside the muzzle' % (BALL_CM, r + 1.5))


if __name__ == '__main__':
    main()
