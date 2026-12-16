"""pickups.py: the floor look of every pickup the set touches, as voxels (owner 2026-12-16: no flat sprites, no full 3D
gun models on the floor). meshes/pickups/*.kvx (tools/make_pickups.py, from one side-view sprite each) are turned into
MD3s with the series' kvx2md3.py, the way BD22 VR Reloaded ships its sprite-made voxels, and hung by MODELDEF on
  - frame F of each VR gun (what it shows lying on the floor: gun.zs SetWorldLook), and
  - the sprite frame of Golden Souls' own ammunition pickups (its classes and behaviour stay; only the look changes).
Scale: 1 map unit taken as 2.54 cm, the series' rule for pickups."""
import os, sys, json, subprocess
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(REPO, 'meshes', 'pickups')
K2M = os.path.join(os.environ.get('RSQ_UBQ', '/home/claude/rsq_ubqseries'), 'lab', 'voxmd3', 'tools', 'kvx2md3.py')
ROWS = json.load(open(os.path.join(SRC, 'pickups.json')))
DIR = 'models/rsqgs/pickups'

def build(out, note):
    d = os.path.join(out, DIR); os.makedirs(d, exist_ok=True); guns = {}
    for r in ROWS:
        o = subprocess.run([sys.executable, '-I', K2M, 'one', os.path.join(SRC, r['name'] + '.kvx'), os.path.join(d, r['name'] + '.md3'), os.path.join(d, r['name'] + '.png'),
                            '--skin', os.path.join(SRC, r['name'] + '.skin.png')], capture_output=True, text=True)
        if o.returncode: raise SystemExit('pickups: %s: %s' % (r['name'], o.stderr or o.stdout))
        if 'gun' in r: guns[r['gun']] = r
    note('pickups: %d voxels (%d guns, %d of Golden Souls\' ammunition pickups)' % (len(ROWS), len(guns), len(ROWS) - len(guns)))
    return guns

def _block(cls, spr, fr, r):
    return ('Model %s\n{\n\tModel 0 "%s/%s.md3"\n\tSkin 0 "%s/%s.png"\n\tScale %.3f %.3f %.3f\n\tAngleOffset 90\n\tFrameIndex %s %s 0 0\n}\n'
            % (cls, DIR, r['name'], DIR, r['name'], r['scale'], r['scale'], r['scale'], spr, fr))
def gun_block(cls, spr, r): return _block(cls, spr, 'F', r)
def actor_blocks():
    return ['// Golden Souls\' ammunition pickups: its own classes, drawn as voxels'] + [_block(r['actor'], r['spr'], r['fr'], r) for r in ROWS if 'actor' in r]
def is_parent_sprite(spr): return any(r.get('spr') == spr for r in ROWS)
